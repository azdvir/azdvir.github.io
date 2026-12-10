# Reads _bibliography/papers.bib at build time and exposes:
#   site.data["pubs"]       publications, newest first (see to_hash for fields)
#   site.data["pub_stats"]  counts, per-line counts and top venues
#   site.data["pub_years"]  [{ "year", "pubs" }] newest first, for the chart
#
# Research lines come from _data/research_lines.yml, short venue names from
# _data/venues.yml and per-paper corrections from _data/pub_overrides.yml.
require "bibtex"

module SiteBibliography
  OWNER_LAST = "dvir".freeze

  ACCENTS = {
    "\\'" => { "a" => "á", "e" => "é", "i" => "í", "o" => "ó", "u" => "ú", "c" => "ć", "n" => "ń", "s" => "ś", "z" => "ź" },
    "\\\"" => { "a" => "ä", "e" => "ë", "i" => "ï", "o" => "ö", "u" => "ü" },
    "\\`" => { "a" => "à", "e" => "è", "i" => "ì", "o" => "ò", "u" => "ù" },
    "\\^" => { "a" => "â", "e" => "ê", "i" => "î", "o" => "ô", "u" => "û" },
    "\\~" => { "a" => "ã", "n" => "ñ", "o" => "õ" },
  }.freeze

  KIND_LABELS = {
    "journal" => "Journal", "conference" => "Conference", "chapter" => "Book chapter",
    "preprint" => "Preprint", "talk" => "Talk", "patent" => "Patent", "thesis" => "Thesis", "editorial" => "Editorial", "other" => "Other",
  }.freeze

  module_function

  # Turn common LaTeX markup into plain text
  def clean(text)
    s = text.to_s.dup
    ACCENTS.each do |cmd, map|
      map.each do |plain, accented|
        s.gsub!("{#{cmd}#{plain}}", accented)
        s.gsub!("#{cmd}{#{plain}}", accented)
        s.gsub!("#{cmd}#{plain}", accented)
      end
    end
    s.gsub!("\\&", "&")
    s.gsub!("--", "–")
    s.gsub!(/\\[a-zA-Z]+\s*/, "")
    s.delete!("{}")
    s.gsub(/\s+/, " ").strip
  end

  def field(entry, name)
    entry.has_field?(name) ? clean(entry[name].to_s) : ""
  end

  def person(name, students)
    first = clean(name.first.to_s)
    last = clean(name.last.to_s)
    {
      "first" => first,
      "last" => last,
      "display" => [first, last].reject(&:empty?).join(" "),
      "owner" => last.downcase == OWNER_LAST,
      "student" => students.include?(last.downcase),
    }
  end

  def person_key(p)
    "#{p['last'].downcase}|#{p['first'][0].to_s.downcase}"
  end

  def kind(entry, venue)
    note = field(entry, :note)
    case entry.type
    when :article then venue =~ /arxiv|preprint|ssrn/i ? "preprint" : "journal"
    when :inproceedings, :conference then "conference"
    when :incollection, :inbook then "chapter"
    when :book then "chapter"
    when :phdthesis, :mastersthesis then "thesis"
    when :misc
      if note =~ /patent/i then "patent"
      elsif note =~ /talk/i then "talk"
      elsif note =~ /editorial/i then "editorial"
      elsif venue =~ /arxiv|preprint|corr|ssrn/i then "preprint"
      else "other"
      end
    else "other"
    end
  end
end

module SiteBibliography
  class Generator < Jekyll::Generator
    safe true
    priority :high

    def generate(site)
      path = File.join(site.source, "_bibliography", "papers.bib")
      return Jekyll.logger.warn("Bibliography:", "#{path} not found") unless File.exist?(path)

      @lines = (site.data["research_lines"] || [])
      @venues = (site.data["venues"] || []).map { |v| [Regexp.new(v["match"], Regexp::IGNORECASE), v["short"]] }
      @overrides = site.data["pub_overrides"] || {}

      @position = 0
      bib = BibTeX.open(path, filter: nil)
      pubs = bib.data.select { |e| e.is_a?(BibTeX::Entry) }.map { |e| to_hash(e) }
      pubs.sort_by! { |p| [-p["year"], p["kind_order"], p["title"]] }
      select_pubs(pubs, site.config["selected_pubs"] || {})

      site.data["pubs"] = pubs
      site.data["pub_stats"] = stats(pubs)
      site.data["pub_years"] = pubs.group_by { |p| p["year"] }.map { |y, ps| { "year" => y, "pubs" => ps } }
      Jekyll.logger.info("Bibliography:", "#{pubs.size} entries loaded")
    end

    private

    KIND_ORDER = %w[journal conference chapter preprint editorial talk patent thesis other].freeze

    # publication_status values that count as published work. Anything else
    # (accepted, submitted, preprint, filed, presented) is listed but not counted.
    COUNTED_STATUS = ["published", "in press"].freeze
    STATUS_LABELS = {
      "in press" => "In press", "accepted" => "Accepted", "submitted" => "Submitted",
      "filed" => "Filed", "preprint" => "Preprint", "presented" => "Presented",
    }.freeze

    # Review status is set explicitly in papers.bib (peer_reviewed, publication_status).
    # A missing field falls back to a guess from the entry type and is reported at build time.
    def review_fields(e, kind)
      pr = SiteBibliography.field(e, :peer_reviewed).downcase
      st = SiteBibliography.field(e, :publication_status).downcase
      missing = []
      if pr.empty?
        missing << "peer_reviewed"
        pr = %w[journal conference chapter].include?(kind) ? "true" : "false"
      end
      if st.empty?
        missing << "publication_status"
        st = { "preprint" => "preprint", "patent" => "filed", "talk" => "presented" }[kind] || "published"
      end
      Jekyll.logger.warn("Bibliography:", "#{e.key}: no #{missing.join(' or ')}, guessed from the entry type") unless missing.empty?
      [pr == "true", st]
    end

    # "Selected publications": the newest counted (peer-reviewed, published) papers, then
    # the most cited ones. Counts come from selected_pubs in _config.yml.
    # Newest = latest year, then latest `issued` month, then earliest in papers.bib.
    def select_pubs(pubs, conf)
      newest_n = (conf["newest"] || 3).to_i
      cited_n = (conf["most_cited"] || 2).to_i
      reviewed = pubs.select { |p| p["counted"] }
      newest =reviewed.sort_by { |p| [-p["year"], -p["issued"].delete("-").to_i, p["position"]] }.first(newest_n)
      cited = (reviewed - newest).select { |p| p["citations"] > 0 }
                                 .sort_by { |p| [-p["citations"], p["position"]] }.first(cited_n)
      chosen = newest + cited
      chosen.each_with_index { |p, i| p["selected"] = true; p["selected_order"] = i }
      pubs.each { |p| p["selected_order"] ||= 99 }
    end

    def to_hash(e)
      ov = @overrides[e.key.to_s] || {}
      venue = [:journal, :booktitle, :school, :howpublished, :publisher]
                .map { |f| SiteBibliography.field(e, f) }.find { |v| !v.empty? } || ""
      students = SiteBibliography.field(e, :students).split(";").map { |s| s.strip.downcase }
      authors = e.has_field?(:author) ? e.author.map { |n| SiteBibliography.person(n, students) } : []
      title = SiteBibliography.field(e, :title)
      kind = ov["kind"] || SiteBibliography.kind(e, venue)
      doi = SiteBibliography.field(e, :doi)
      url = SiteBibliography.field(e, :url)
      line = ov["line"] || classify(title, venue)
      peer_reviewed, status = review_fields(e, kind)

      {
        "key" => e.key.to_s,
        "kind" => kind,
        "kind_label" => SiteBibliography::KIND_LABELS[kind],
        "kind_order" => KIND_ORDER.index(kind) || 99,
        "peer_reviewed" => peer_reviewed,
        "status" => status,
        "status_label" => STATUS_LABELS[status],
        # Counted in the totals, charts and selected list: peer-reviewed and published
        "counted" => peer_reviewed && COUNTED_STATUS.include?(status),
        "title" => title,
        "lang_title" => SiteBibliography.field(e, :lang_title),
        "language" => SiteBibliography.field(e, :language),
        "authors" => authors,
        "student_first" => authors.first && authors.first["student"],
        "year" => SiteBibliography.field(e, :year).to_i,
        "venue" => venue,
        "venue_short" => ov["venue_short"] || short_venue(venue),
        "volume" => SiteBibliography.field(e, :volume),
        "number" => SiteBibliography.field(e, :number),
        "pages" => SiteBibliography.field(e, :pages),
        "note" => SiteBibliography.field(e, :note),
        "doi" => doi,
        "link" => doi.empty? ? url : "https://doi.org/#{doi}",
        "core" => SiteBibliography.field(e, :core),
        "quartile" => SiteBibliography.field(e, :quartile),
        "selected" => false,
        "position" => @position = (@position || 0) + 1,
        "citations" => SiteBibliography.field(e, :citations).to_i,
        "issued" => SiteBibliography.field(e, :issued),
        "line" => line,
        "search" => [title, venue, authors.map { |a| a["display"] }.join(" ")].join(" ").downcase,
      }
    end

    def classify(title, _venue)
      t = title.downcase
      # Keywords match at the start of a word, so "api" does not match "rapid"
      hit = @lines.find { |l| (l["keywords"] || []).any? { |k| t =~ /(?<![a-z0-9])#{Regexp.escape(k.to_s.downcase)}/ } }
      (hit || @lines.find { |l| l["fallback"] } || {})["id"]
    end

    def short_venue(venue)
      hit = @venues.find { |re, _| venue =~ re }
      hit ? hit[1] : venue.sub(/^(Proceedings of (the )?)/i, "")
    end

    def stats(pubs)
      by_kind = Hash.new(0)
      pubs.each { |p| by_kind[p["kind"]] += 1 }

      coauthors = {}
      pubs.each do |p|
        p["authors"].each do |a|
          next if a["owner"]
          coauthors[SiteBibliography.person_key(a)] ||= a["display"]
        end
      end

      reviewed = pubs.select { |p| p["counted"] }
      lines =@lines.map do |l|
        own = reviewed.select { |p| p["line"] == l["id"] }
        line_years = own.map { |p| p["year"] }.reject(&:zero?)
        l.merge(
          "count" => own.size,
          "all_count" => pubs.count { |p| p["line"] == l["id"] },
          "journal" => own.count { |p| p["kind"] == "journal" },
          "conference" => own.count { |p| p["kind"] == "conference" },
          "student_first" => own.count { |p| p["student_first"] },
          "first_year" => line_years.min,
          "last_year" => line_years.max,
          "venues" => own.map { |p| p["venue_short"] }.tally.sort_by { |v, c| [-c, v] }.first(8).map(&:first),
        )
      end
      lines.sort_by! { |l| l["order"] || 99 }

      venues = reviewed.map { |p| p["venue_short"] }.tally.sort_by { |v, c| [-c, v] }
      years = reviewed.map { |p| p["year"] }.reject(&:zero?)

      {
        "total" => pubs.size,
        "journal" => by_kind["journal"],
        "conference" => by_kind["conference"],
        "chapter" => by_kind["chapter"],
        "preprint" => by_kind["preprint"],
        "patent" => by_kind["patent"],
        "talk" => by_kind["talk"],
        "thesis" => by_kind["thesis"],
        "editorial" => by_kind["editorial"],
        "peer_reviewed" => reviewed.size,
        "coauthors" => coauthors.size,
        "first_year" => years.min,
        "last_year" => years.max,
        "lines" => lines,
        "top_venues" => venues.first(18).map { |v, c| { "name" => v, "count" => c } },
      }
    end
  end
end
