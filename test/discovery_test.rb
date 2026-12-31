# frozen_string_literal: true

require_relative '../services/lekalo-ruby-discovery'

request = {
  protocol: 'lekalo/runtime/v1', request_id: 'sha256:' + '0' * 64, operation: 'discovery.inspect',
  input: { schema: 'lekalo/discovery/v1',
           files: %w[Gemfile.lock Gemfile rb/Gemfile rb/gemfile].map { |path| { path: path } } }
}
reply = JSON.parse(RubyDiscovery.respond(JSON.generate(request)))
raise unless reply.fetch('request_id') == request[:request_id]
result = reply.fetch('result')
raise unless result['manifests'].map { |m| m['path'] } == %w[Gemfile rb/Gemfile]
raise unless result['hints'].map { |m| m.values_at('label', 'confidence') } == [['ruby', 'medium']] * 2

[{ request_id: 'bad' }, { operation: 'check' }, { extra: true },
 { input: request[:input].merge(files: [nil]) },
 { input: request[:input].merge(files: [{ path: 'a' }] * 10_001) }].each do |change|
  begin
    RubyDiscovery.respond(JSON.generate(request.merge(change)))
    raise 'Invalid request accepted'
  rescue ArgumentError
    next
  end
end
