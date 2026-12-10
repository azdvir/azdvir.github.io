# Liquid filter: {{ text | org_links }}
# Turns mentions of the organisations listed in _data/profile.yml (orgs:) into
# links. Longest names win, text already inside a link is left alone, and
# each mention is linked only once per call.
module OrgLinks
  def org_links(input)
    text = input.to_s
    orgs = @context.registers[:site].data.dig("profile", "orgs") || []
    names = orgs.flat_map { |o| o["names"].map { |n| [n, o["url"]] } }.sort_by { |n, _| -n.length }
    return text if names.empty?

    pattern = Regexp.new(names.map { |n, _| "(?<![\\w-])#{Regexp.escape(n)}(?![\\w-])" }.join("|"))
    urls = names.to_h

    depth = 0
    text.split(/(<[^>]+>)/).map do |part|
      if part.start_with?("<")
        depth += 1 if part =~ /\A<a[\s>]/i
        depth -= 1 if part =~ /\A<\/a>/i
        part
      elsif depth.positive?
        part
      else
        part.gsub(pattern) { |m| %(<a href="#{urls[m]}">#{m}</a>) }
      end
    end.join
  end
end

Liquid::Template.register_filter(OrgLinks)
