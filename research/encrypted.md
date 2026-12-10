---
title: Encrypted traffic classification
line: encrypted
permalink: /research/encrypted/
layout: research-line
---
More than 90% of internet traffic is encrypted, so the classic way to understand a network, reading packet payloads, no longer works. We build machine learning models that identify applications, services, video titles and even malware from what encryption leaves visible: packet sizes and timing, flow statistics and TLS metadata.

Early work showed how much leaks through encryption, from the title of the video a user is watching to their operating system and browser. Recent work focuses on models that keep working as traffic changes: classification by retrieval that adds new classes without retraining, out-of-distribution detection, data augmentation and early prediction, signal-processing features, and classification of post-quantum encrypted traffic. We also release open tools for the community, such as the OSF-EIMTC framework.
