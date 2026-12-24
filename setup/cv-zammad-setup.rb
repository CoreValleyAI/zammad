# Core Valley Zammad baseline (idempotent): rails r /tmp/cv-zammad-setup.rb
Setting.set('organization', 'Core Valley')
Setting.set('product_name', 'Core Valley Helpdesk')
Setting.set('timezone_default', 'Asia/Kathmandu')
Setting.set('user_create_account', false)
Setting.set('two_factor_authentication_method_authenticator_app', true) # required for the Agent role by default
Setting.set('postmaster_sender_based_on_reply_to', 'as_sender_of_email') # FormSubmit mail: visitor is in Reply-To

sig = Signature.find(1)
sig.update!(name: 'Core Valley', body: "\#{user.firstname} \#{user.lastname}<br>Core Valley<br>Dhobighat, Kathmandu, Nepal · <a href=\"https://www.corevalley.ai\">www.corevalley.ai</a>")

requests = Group.find(1)
requests.update!(name: 'Requests', note: 'Catch-all for requests@corevalley.ai and the website forms.')
groups = { 'Requests' => requests }
{ 'Customer-Support' => 'Help with existing customers and workloads.', 'Internal-IT' => 'Staff IT requests.', 'NOC' => 'Platform alerts and incidents.' }.each do |name, note|
  groups[name] = Group.find_or_create_by!(name: name) { |g| g.note = note; g.signature_id = sig.id; g.active = true; g.created_by_id = 1; g.updated_by_id = 1 }
end
User.with_permissions('admin').where.not(id: 1).each do |u|
  u.group_names_access_map = groups.keys.index_with { 'full' }
  u.save!
end

day = ->(on, from, to) { { active: on, timeframes: [[from, to]] } }
biz = Calendar.find(1)
biz.update!(name: 'Nepal business hours', timezone: 'Asia/Kathmandu', default: true, public_holidays: {}, ical_url: nil,
  business_hours: %w[mon tue wed thu fri sat sun].index_with { |d| day.(d != 'sat', '10:00', '18:00') })
always = Calendar.find_or_create_by!(name: '24x7') do |c|
  c.timezone = 'Asia/Kathmandu'; c.default = false; c.public_holidays = {}; c.created_by_id = 1; c.updated_by_id = 1
  c.business_hours = %w[mon tue wed thu fri sat sun].index_with { day.(true, '00:00', '23:59') }
end

high = Ticket::Priority.find_by!(name: '3 high')
Sla.find_or_initialize_by(name: 'Critical (3 high): 30 min, 24x7').update!(calendar_id: always.id, first_response_time: 30,
  condition: { 'ticket.priority_id' => { 'operator' => 'is', 'value' => [high.id.to_s] } }, created_by_id: 1, updated_by_id: 1)
Sla.find_or_initialize_by(name: 'Standard: 1 working day').update!(calendar_id: biz.id, first_response_time: 480,
  condition: {}, created_by_id: 1, updated_by_id: 1)

auto = Trigger.find_by!(name: 'auto reply (on new tickets)')
perform = auto.perform
perform['notification.email']['body'] = "<div>Thank you for contacting Core Valley. We have your request <b>(\#{config.ticket_hook}\#{ticket.number})</b> and will reply within one working day (Sunday to Friday, Nepal time).</div><br/><div>To add anything, reply to this email and keep the reference in the subject.</div><br/><div>Core Valley</div>"
auto.update!(perform: perform)

# Website form subjects: "<route title> — <org> (<ref>)" (components/forms/ascent.tsx) and "Application: <role>" (jobs form)
{ 'workloads' => 'Run AI workloads —', 'partner' => 'Partner with us —', 'press' => 'Press —',
  'support' => 'Support —', 'careers' => 'Application:' }.each do |tag, prefix|
  perform = { 'ticket.tags' => { 'operator' => 'add', 'value' => tag } }
  perform['ticket.group_id'] = { 'value' => groups['Customer-Support'].id.to_s } if tag == 'support'
  Trigger.find_or_initialize_by(name: "route: website form #{tag}").update!(active: true, activator: 'action', execution_condition_mode: 'selective',
    condition: { 'ticket.action' => { 'operator' => 'is', 'value' => 'create' }, 'ticket.title' => { 'operator' => 'starts with', 'value' => prefix } },
    perform: perform, created_by_id: 1, updated_by_id: 1)
end
puts 'baseline applied'
