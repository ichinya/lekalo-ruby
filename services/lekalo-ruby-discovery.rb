# frozen_string_literal: true

require 'json'

module RubyDiscovery
  LIMIT = 8 << 20
  PROTOCOL = 'lekalo/runtime/v1'
  SCHEMA = 'lekalo/discovery/v1'

  # Gemfile names are observations. Never load a Gemfile or evaluate its content.
  def self.discover(input)
    files = input['files']
    raise ArgumentError unless input['schema'] == SCHEMA && files.is_a?(Array) && files.size <= 10_000

    manifests = []
    hints = []
    files.each do |file|
      path = file['path'] if file.is_a?(Hash)
      raise ArgumentError unless path.is_a?(String)
      next unless path.rpartition('/').last == 'Gemfile'

      manifests << { detail: 'ruby', path: path }
      hints << { confidence: 'medium', field: nil, kind: 'language', label: 'ruby', path: path }
    end
    { gates: [], hints: hints, managers: [], manifests: manifests, modules: [],
      names: [], refused: [], schema: SCHEMA, tools: [], workspaces: [] }
  end

  def self.respond(data)
    raise ArgumentError if data.bytesize > LIMIT || !data.valid_encoding?

    request = JSON.parse(data, max_nesting: 127)
    raise ArgumentError unless request.is_a?(Hash) && request.keys.sort == %w[input operation protocol request_id]
    id = request['request_id']
    input = request['input']
    raise ArgumentError unless request['protocol'] == PROTOCOL && input.is_a?(Hash)
    raise ArgumentError unless id.is_a?(String) && id.match?(/\Asha256:[0-9a-f]{64}\z/)

    result = case request['operation']
             when 'describe'
               { capabilities: ['discovery/v1'], id: 'lekalo-ruby',
                 operations: %w[discovery.describe discovery.inspect], rules_api: [], version: '0.1.0' }
             when 'discovery.describe'
               { files: ['Gemfile'], reads: [], schema: SCHEMA }
             when 'discovery.inspect'
               discover(input)
             else
               raise ArgumentError
             end
    response = JSON.generate(protocol: PROTOCOL, request_id: id, result: result)
    raise ArgumentError if response.bytesize > LIMIT

    response
  end
end

if $PROGRAM_NAME == __FILE__
  begin
    raw = STDIN.binmode.read(RubyDiscovery::LIMIT + 1).to_s.force_encoding(Encoding::UTF_8)
    STDOUT.binmode.write(RubyDiscovery.respond(raw))
  rescue ArgumentError, JSON::JSONError
    warn 'Invalid discovery request'
    exit 1
  end
end
