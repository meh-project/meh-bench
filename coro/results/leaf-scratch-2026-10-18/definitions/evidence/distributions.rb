require 'csv'
out=File.dirname(__FILE__)
median=->(a) { a.sort[a.size/2] }
%w[timing confirmation].each do |cohort|
	rows=CSV.read(out+"/#{cohort}/samples.tsv",headers:true,col_sep:"\t").map(&:to_h)
	CSV.open(out+"/#{cohort}/distributions.tsv",'w',col_sep:"\t") do |csv|
		keys=%w[fixture count family workers]
		csv << keys+%w[pairs baseline_median_ms candidate_median_ms median_change_percent paired_median_change_percent baseline_p95_ms candidate_p95_ms baseline_median_RSS_KiB candidate_median_RSS_KiB baseline_max_RSS_KiB candidate_max_RSS_KiB]
		rows.group_by { |r| keys.map { |k| r.fetch(k) } }.sort.each do |key,rs|
			groups=%w[baseline candidate].map { |v| rs.select { |r| r.fetch('variant')==v }.sort_by { |r| Integer(r.fetch('sample')) } }
			n=cohort=='timing' ? 11 : 15
			raise 'incomplete samples' unless groups.all? { |g| g.size==n && g.map { |r| Integer(r.fetch('sample')) }==(1..n).to_a }
			times=groups.map { |g| g.map { |r| Integer(r.fetch('elapsed_ns')) } }
			rss=groups.map { |g| g.map { |r| Integer(r.fetch('peak_rss_bytes'))/1024.0 } }
			m=times.map { |a| median.call(a) }
			paired=times[0].zip(times[1]).map { |b,c| c.to_f/b }
			csv << key+[n,*m.map { |x| x/1e6 },(m[1].to_f/m[0]-1)*100,(median.call(paired)-1)*100,
				*times.map { |a| a.sort[(n*0.95).ceil-1]/1e6 },*rss.map { |a| median.call(a) },*rss.map(&:max)]
		end
	end
end
