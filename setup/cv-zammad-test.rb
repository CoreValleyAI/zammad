mail = ->(subject) { "From: FormSubmit <submissions@formsubmit.co>\nReply-To: Test Visitor <visitor@example.com>\nTo: requests@corevalley.ai\nSubject: #{subject}\nContent-Type: text/plain; charset=UTF-8\n\nTest submission.\n" }
created = []
had_recipient = User.exists?(email: 'requests@corevalley.ai') # Zammad adds the To address as a user; a third user hides the first-admin setup
{ 'Support — Acme Labs (CV-TEST1)' => ['Customer-Support', 'support'],
  'Run AI workloads — Acme Labs (CV-TEST2)' => ['Requests', 'workloads'],
  'Application: GPU Engineer (Platform)' => ['Requests', 'careers'] }.each do |subj, (want_group, want_tag)|
  ticket, = Channel::EmailParser.new.process({ trusted: false }, mail.(subj).encode('UTF-8'))
  TransactionDispatcher.commit; Scheduler.worker(true) rescue nil
  ticket.reload; created << ticket
  tags = ticket.tag_list
  ok = ticket.group.name == want_group && tags.include?(want_tag) && ticket.customer.email == 'visitor@example.com'
  puts "#{ok ? 'PASS' : 'FAIL'} #{subj[0,30]} -> group=#{ticket.group.name} tags=#{tags} customer=#{ticket.customer.email} sla=#{Sla.for_ticket(ticket)&.name} first_response_due=#{ticket.first_response_escalation_at&.in_time_zone('Asia/Kathmandu')}"
end
t = created.first; t.update!(priority: Ticket::Priority.find_by!(name: '3 high'))
puts "high priority -> sla=#{Sla.for_ticket(t).name} due=#{t.reload.first_response_escalation_at&.in_time_zone('Asia/Kathmandu')}"
puts "auto-replies queued: " + created.map { |x| x.articles.where(sender: Ticket::Article::Sender.find_by(name: 'System')).count }.inspect
created.each(&:destroy!)
User.find_by(email: 'visitor@example.com')&.destroy!
User.find_by(email: 'requests@corevalley.ai')&.destroy! unless had_recipient
puts "cleaned up; tickets left: #{Ticket.where('title LIKE ?', '%CV-TEST%').count}"
