# frozen_string_literal: true

require 'spec_helper'
require 'digest/md5'

describe 'nginx::resource::location' do
  on_supported_os.each do |os, facts|
    context "on #{os} with Facter #{facts[:facterversion]} and Puppet #{facts[:puppetversion]}" do
      let(:facts) do
        facts
      end

      let :title do
        'rspec-test'
      end
      let :pre_condition do
        [
          'include nginx',
        ]
      end

      describe 'os-independent items' do
        describe 'basic assumptions' do
          let :params do
            {
              www_root: '/var/www/rspec',
              server: 'server1',
            }
          end

          it { is_expected.to contain_class('nginx::config') }
          it { is_expected.to contain_concat__fragment('server1-500-33c6aa94600c830ad2d316bb4db36724').with_content(%r{location rspec-test}) }
          it { is_expected.not_to contain_file('/etc/nginx/fastcgi.conf') }
          it { is_expected.not_to contain_concat__fragment('server1-800-rspec-test-ssl') }
          it { is_expected.not_to contain_file('/etc/nginx/rspec-test_htpasswd') }
        end

        describe 'server/location configuration files' do
          context 'when we have one location and one server' do
            let(:params) { { location: 'my_location', proxy: 'proxy_value', server: 'server1' } }

            it { is_expected.to compile.with_all_deps }
            it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}") }
            it { is_expected.not_to contain_concat__fragment("server2-500-#{Digest::MD5.hexdigest(params[:location].to_s)}") }
          end

          context 'when we have one location and two server' do
            let(:params) { { location: 'my_location', proxy: 'proxy_value', server: %w[server1 server2] } }

            it { is_expected.to compile.with_all_deps }
            it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}") }
            it { is_expected.to contain_concat__fragment("server2-500-#{Digest::MD5.hexdigest(params[:location].to_s)}") }
          end
        end

        describe 'server/location_header template content' do
          [
            {
              title: 'should set the location',
              attr: 'location',
              value: 'my_location',
              match: '  location my_location {',
            },
            {
              title: 'should not set internal',
              attr: 'internal',
              value: false,
              notmatch: %r{internal;},
            },
            {
              title: 'should set internal',
              attr: 'internal',
              value: true,
              match: '    internal;',
            },
            {
              title: 'should not set mp4',
              attr: 'mp4',
              value: false,
              notmatch: %r{mp4;},
            },
            {
              title: 'should set mp4',
              attr: 'mp4',
              value: true,
              match: '    mp4;',
            },
            {
              title: 'should not set flv',
              attr: 'flv',
              value: false,
              notmatch: %r{flv;},
            },
            {
              title: 'should set flv',
              attr: 'flv',
              value: true,
              match: '    flv;',
            },
            {
              title: 'should set dav_methods',
              attr: 'dav_methods',
              value: %w[PUT DELETE MKCOL COPY MOVE],
              match: '    dav_methods PUT DELETE MKCOL COPY MOVE;',
            },
            {
              title: 'should set dav_access',
              attr: 'dav_access',
              value: 'user:rw group:rw all:r',
              match: '    dav_access user:rw group:rw all:r;',
            },
            {
              title: 'should set create_full_put_path',
              attr: 'create_full_put_path',
              value: 'on',
              match: '    create_full_put_path on;',
            },
            {
              title: 'should set min_delete_depth',
              attr: 'min_delete_depth',
              value: 2,
              match: '    min_delete_depth 2;',
            },
            {
              title: 'should set location_satisfy',
              attr: 'location_satisfy',
              value: 'any',
              match: '    satisfy any;',
            },
            {
              title: 'should set limit_zone',
              attr: 'limit_zone',
              value: 'myzone1',
              match: '    limit_req zone=myzone1;',
            },
            {
              title: 'should set multiple limit_zone',
              attr: 'limit_zone',
              value: %w[myzone1 myzone2],
              match: [
                '    limit_req zone=myzone1;',
                '    limit_req zone=myzone2;',
              ],
            },
            {
              title: 'should set expires',
              attr: 'expires',
              value: '33d',
              match: '    expires 33d;',
            },
            {
              title: 'should set location_allow (flat array)',
              attr: 'location_allow',
              value: %w[127.0.0.1 10.0.0.1],
              match: [
                '    allow 127.0.0.1;',
                '    allow 10.0.0.1;',
              ],
            },
            {
              title: 'should set location_allow (nested array)',
              attr: 'location_allow',
              value: ['127.0.0.1', '10.0.0.1', ['127.0.0.2', '10.0.0.2']],
              match: [
                '    allow 127.0.0.1;',
                '    allow 10.0.0.1;',
                '    allow 127.0.0.2;',
                '    allow 10.0.0.2;',
              ],
            },
            {
              title: 'should set location_deny',
              attr: 'location_deny',
              value: %w[127.0.0.1 10.0.0.1],
              match: [
                '    deny 127.0.0.1;',
                '    deny 10.0.0.1;',
              ],
            },
            {
              title: 'should contain ordered prepended directives',
              attr: 'location_cfg_prepend',
              value: { 'test1' => 'test value 1', 'test2' => ['test value 2a', 'test value 2b'],
                       'test3' => { 'subtest1' => ['"sub test value1a"', '"sub test value1b"'],
                                    'subtest2' => '"sub test value2"', }, },
              match: [
                '    test1 test value 1;',
                '    test2 test value 2a;',
                '    test2 test value 2b;',
                '    test3 subtest1 "sub test value1a";',
                '    test3 subtest1 "sub test value1b";',
                '    test3 subtest2 "sub test value2";',
              ],
            },
            {
              title: 'should contain custom prepended directives',
              attr: 'location_custom_cfg_prepend',
              value: { 'test1' => 'bar', 'test2' => %w[foobar barbaz],
                       'test3' => { 'subtest1' => ['"sub test value1a"', '"sub test value1b"'],
                                    'subtest2' => '"sub test value2"', }, },
              match: [
                %r{^ +test1\s+bar},
                %r{^ +test2\s+foobar},
                %r{^ +test2\s+barbaz},
                %r{^ +test3\s+subtest1 "sub test value1a"},
                %r{^ +test3\s+subtest1 "sub test value1b"},
                %r{^ +test3\s+subtest2 "sub test value2"},
              ],
            },
            {
              title: 'should contain custom prepended directives as array',
              attr: 'location_custom_cfg_prepend',
              value: [
                'if ($request_method != POST) { return 405; }',
                'location /bar { return 404; }',
              ],
              match: [
                %r{^    if \(\$request_method != POST\) \{ return 405; \}$},
                %r{^    location /bar \{ return 404; \}$},
              ],
            },
            {
              title: 'should contain raw_prepend directives',
              attr: 'raw_prepend',
              value: [
                'if (a) {',
                '  b;',
                '}',
              ],
              match: %r{^\s+if \(a\) \{\n\s++b;\n\s+\}},
            },
            {
              title: 'should contain rewrite rules',
              attr: 'rewrite_rules',
              value: [
                '^(/download/.*)/media/(.*)\..*$ $1/mp3/$2.mp3 last',
                '^(/download/.*)/media/(.*)\..*$ $1/mp3/$2.ra  last',
                '^/users/(.*)$ /show?user=$1? last',
              ],
              match: [
                %r{rewrite \^\(/download/\.\*\)/media/\(\.\*\)\\\.\.\*\$ \$1/mp3/\$2\.mp3 last},
                %r{rewrite \^\(/download/\.\*\)/media/\(\.\*\)\\\.\.\*\$ \$1/mp3/\$2\.ra  last},
                %r{rewrite \^/users/\(\.\*\)\$ /show\?user=\$1\? last},
              ],
            },
            {
              title: 'should not set rewrite_rules',
              attr: 'rewrite_rules',
              value: [],
              notmatch: %r{rewrite},
            },
            {
              title: 'should not set absolute_redirect',
              attr: 'absolute_redirect',
              value: :undef,
              notmatch: %r{absolute_redirect},
            },
            {
              title: 'should set absolute_redirect off',
              attr: 'absolute_redirect',
              value: 'off',
              match: '  absolute_redirect off;',
            },
            {
              title: 'should set auth_basic',
              attr: 'auth_basic',
              value: 'value',
              match: '    auth_basic           "value";',
            },
            {
              title: 'should set auth_basic_user_file',
              attr: 'auth_basic_user_file',
              value: 'value',
              match: '    auth_basic_user_file value;',
            },
            {
              title: 'should set auth_request',
              attr: 'auth_request',
              value: 'value',
              match: %r{\s+auth_request\s+value;},
            },
            {
              title: 'should not set client_max_body_size by default',
              attr: 'client_max_body_size',
              value: :undef,
              notmatch: %r{client_max_body_size},
            },
            {
              title: 'should set client_max_body_size',
              attr: 'client_max_body_size',
              value: '100m',
              match: %r{\s+client_max_body_size\s+100m;},
            },
            {
              title: 'should set client_max_body_size with bytes',
              attr: 'client_max_body_size',
              value: '1048576',
              match: %r{\s+client_max_body_size\s+1048576;},
            },
            {
              title: 'should not set client_body_timeout by default',
              attr: 'client_body_timeout',
              value: :undef,
              notmatch: %r{client_body_timeout},
            },
            {
              title: 'should set client_body_timeout',
              attr: 'client_body_timeout',
              value: '120s',
              match: %r{\s+client_body_timeout\s+120s;},
            },
            {
              title: 'should set client_body_timeout with minutes',
              attr: 'client_body_timeout',
              value: '2m',
              match: %r{\s+client_body_timeout\s+2m;},
            },
            {
              title: 'should not set client_body_buffer_size by default',
              attr: 'client_body_buffer_size',
              value: :undef,
              notmatch: %r{client_body_buffer_size},
            },
            {
              title: 'should set client_body_buffer_size',
              attr: 'client_body_buffer_size',
              value: '256k',
              match: %r{\s+client_body_buffer_size\s+256k;},
            },
            {
              title: 'should set client_body_buffer_size with megabytes',
              attr: 'client_body_buffer_size',
              value: '1m',
              match: %r{\s+client_body_buffer_size\s+1m;},
            },
            {
              title: 'should not set send_timeout by default',
              attr: 'send_timeout',
              value: :undef,
              notmatch: %r{\bsend_timeout\b},
            },
            {
              title: 'should set send_timeout',
              attr: 'send_timeout',
              value: '90s',
              match: %r{\s+send_timeout\s+90s;},
            },
            {
              title: 'should set send_timeout with minutes',
              attr: 'send_timeout',
              value: '5m',
              match: %r{\s+send_timeout\s+5m;},
            },
            {
              title: 'should set reset_timedout_connection',
              attr: 'reset_timedout_connection',
              value: 'on',
              match: %r{^\s+reset_timedout_connection\s+on;},
            },
            {
              title: 'should not set set_real_ip_from',
              attr: 'set_real_ip_from',
              value: :undef,
              notmatch: %r{set_real_ip_from},
            },
            {
              title: 'should set set_real_ip_from with single value',
              attr: 'set_real_ip_from',
              value: '192.168.1.0/24',
              match: %r{^\s+set_real_ip_from\s+192\.168\.1\.0/24;},
            },
            {
              title: 'should set set_real_ip_from with multiple values',
              attr: 'set_real_ip_from',
              value: ['192.168.1.0/24', '10.0.0.0/8'],
              match: [
                %r{^\s+set_real_ip_from\s+192\.168\.1\.0/24;},
                %r{^\s+set_real_ip_from\s+10\.0\.0\.0/8;},
              ],
            },
            {
              title: 'should not set real_ip_header',
              attr: 'real_ip_header',
              value: :undef,
              notmatch: %r{real_ip_header},
            },
            {
              title: 'should set real_ip_header',
              attr: 'real_ip_header',
              value: 'X-Forwarded-For',
              match: %r{^\s+real_ip_header\s+X-Forwarded-For;},
            },
            {
              title: 'should not set real_ip_recursive',
              attr: 'real_ip_recursive',
              value: :undef,
              notmatch: %r{real_ip_recursive},
            },
            {
              title: 'should set real_ip_recursive',
              attr: 'real_ip_recursive',
              value: 'on',
              match: %r{^\s+real_ip_recursive\s+on;},
            },
            {
              title: 'access_log undef',
              attr: 'access_log',
              value: :undef,
              notmatch: %r{\s+access_log\s+.+;},
            },
            {
              title: 'disabling access_log ',
              attr: 'access_log',
              value: 'off',
              match: %r{\s+access_log\s+off;},
            },
            {
              title: 'override access_log ',
              attr: 'access_log',
              value: '/var/log/nginx/specific-location.log',
              match: %r{\s+access_log\s+/var/log/nginx/specific-location\.log;},
            },
            {
              title: 'override access_log with an array',
              attr: 'access_log',
              value: [
                '/var/log/nginx/specific-location.log',
                'syslog:server=10.0.0.1',
              ],
              match: [
                %r{\s+access_log\s+/var/log/nginx/specific-location\.log;},
                %r{\s+access_log\s+syslog:server=10\.0\.0\.1\s*;},
              ],
            },
            {
              title: 'enabling logging errors not found',
              attr: 'log_not_found',
              value: 'off',
              match: %r{\s+log_not_found\s+off;},
            },
            {
              title: 'enabling logging errors not found',
              attr: 'log_not_found',
              value: 'on',
              match: %r{\s+log_not_found\s+on;},
            },
            {
              title: 'should set error_log',
              attr: 'error_log',
              value: '/path/to/error.log',
              match: '    error_log             /path/to/error.log;',
            },
            {
              title: 'should allow multiple error_log directives',
              attr: 'error_log',
              value: ['/path/to/error.log', 'syslog:server=localhost'],
              match: [
                '    error_log             /path/to/error.log;',
                '    error_log             syslog:server=localhost;',
              ],
            },
            {
              title: 'should not include error_log in server when set to absent',
              attr: 'error_log',
              value: 'absent',
              notmatch: 'error_log',
            },
          ].each do |param|
            context "when #{param[:attr]} is #{param[:value]}" do
              let(:default_params) { { location: 'location', proxy: 'proxy_value', server: 'server1' } }
              let(:params) { default_params.merge(param[:attr].to_sym => param[:value]) }

              it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}") }

              it param[:title] do
                fragment = "server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}"
                matches  = Array(param[:match])

                if matches.all? { |m| m.is_a? Regexp }
                  matches.each { |item| is_expected.to contain_concat__fragment(fragment).with_content(item) }
                else
                  lines = catalogue.resource('concat::fragment', fragment).send(:parameters)[:content].split("\n")
                  expect(lines & matches).to eq(matches)
                end

                Array(param[:notmatch]).each do |item|
                  is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}").without_content(item)
                end
              end
            end
          end
        end

        describe 'server/location_footer template content' do
          [
            {
              title: 'should contain ordered appended directives',
              attr: 'location_cfg_append',
              value: { 'test1' => 'test value 1', 'test2' => ['test value 2a', 'test value 2b'],
                       'test3' => { 'subtest1' => ['"sub test value1a"', '"sub test value1b"'],
                                    'subtest2' => '"sub test value2"', }, },
              match: [
                '    test1 test value 1;',
                '    test2 test value 2a;',
                '    test2 test value 2b;',
                '    test3 subtest1 "sub test value1a";',
                '    test3 subtest1 "sub test value1b";',
                '    test3 subtest2 "sub test value2";',
              ],
            },
            {
              title: 'should contain include directives',
              attr: 'include',
              value: ['/file1', '/file2'],
              match: [
                %r{^\s+include\s+/file1;},
                %r{^\s+include\s+/file2;},
              ],
            },
            {
              title: 'should contain custom appended directives',
              attr: 'location_custom_cfg_append',
              value: { 'test1' => 'bar', 'test2' => %w[foobar barbaz],
                       'test3' => { 'subtest1' => ['"sub test value1a"', '"sub test value1b"'],
                                    'subtest2' => '"sub test value2"', }, },
              match: [
                %r{^ +test1\s+bar},
                %r{^ +test2\s+foobar},
                %r{^ +test2\s+barbaz},
                %r{^ +test3\s+subtest1 "sub test value1a"},
                %r{^ +test3\s+subtest1 "sub test value1b"},
                %r{^ +test3\s+subtest2 "sub test value2"},
              ],
            },
            {
              title: 'should contain custom appended directives as array',
              attr: 'location_custom_cfg_append',
              value: [
                'if ($request_method != POST) { return 405; }',
                'location /bar { return 404; }',
              ],
              match: [
                %r{^    if \(\$request_method != POST\) \{ return 405; \}$},
                %r{^    location /bar \{ return 404; \}$},
              ],
            },
            {
              title: 'should contain raw_append directives',
              attr: 'raw_append',
              value: [
                'if (a) {',
                '  b;',
                '}',
              ],
              match: %r{^\s+if \(a\) \{\n\s++b;\n\s+\}},
            },
          ].each do |param|
            context "when #{param[:attr]} is #{param[:value]}" do
              let(:default_params) { { location: 'location', proxy: 'proxy_value', server: 'server1' } }
              let(:params) { default_params.merge(param[:attr].to_sym => param[:value]) }

              it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}") }

              it param[:title] do
                fragment = "server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}"
                matches  = Array(param[:match])

                if matches.all? { |m| m.is_a? Regexp }
                  matches.each { |item| is_expected.to contain_concat__fragment(fragment).with_content(item) }
                else
                  lines = catalogue.resource('concat::fragment', fragment).send(:parameters)[:content].split("\n")
                  expect(lines & matches).to eq(matches)
                end

                Array(param[:notmatch]).each do |item|
                  is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}").without_content(item)
                end
              end

              it 'ends with a closing brace' do
                fragment = "server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}"
                content = catalogue.resource('concat::fragment', fragment).send(:parameters)[:content]
                expect(content.split("\n").reject { |l| l =~ %r{^(\s*#|$)} }.last.strip).to eq('}')
              end
            end
          end
        end

        describe 'server_location_alias template content' do
          let :default_params do
            {
              location: 'location',
              server: 'server1',
              location_alias: 'value',
              www_root: '/some/path',
            }
          end

          context 'location_alias template with default params' do
            let(:params) { default_params }

            it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}") }

            it 'sets alias' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}")
                .with_content(%r{^\s+alias\s+value;})
            end

            it "doesn't set try_files" do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}")
                .without_content(%r{^\s+try_files[^;]+;})
            end

            it "doesn't set autoindex" do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}")
                .without_content(%r{^ +autoindex[^;]+;})
            end

            it "doesn't set root" do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}")
                .without_content(%r{^ +root[^;]+;})
            end
          end

          [
            {
              title: 'should set autoindex',
              attr: 'autoindex',
              value: 'on',
              match: '    autoindex on;',
            },
            {
              title: 'should set autoindex_format',
              attr: 'autoindex_format',
              value: 'html',
              match: '    autoindex_format html;',
            },
            {
              title: 'should set try_file(s)',
              attr: 'try_files',
              value: %w[name1 name2],
              match: '    try_files name1 name2;',
            },
            {
              title: 'should set index_file(s)',
              attr: 'index_files',
              value: %w[name1 name2],
              match: '    index     name1 name2;',
            },
            {
              title: 'should not set index_file(s)',
              attr: 'index_files',
              value: [],
              notmatch: %r{\s+index\s+},
            },
          ].each do |param|
            context "when #{param[:attr]} is #{param[:value]}" do
              let(:params) { default_params.merge(param[:attr].to_sym => param[:value]) }

              it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}") }

              it param[:title] do
                fragment = "server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}"
                matches  = Array(param[:match])

                if matches.all? { |m| m.is_a? Regexp }
                  matches.each { |item| is_expected.to contain_concat__fragment(fragment).with_content(item) }
                else
                  lines = catalogue.resource('concat::fragment', fragment).send(:parameters)[:content].split("\n")
                  expect(lines & matches).to eq(matches)
                end

                Array(param[:notmatch]).each do |item|
                  is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}").without_content(item)
                end
              end
            end
          end
        end

        describe 'server_location_add_header template content' do
          let :default_params do
            {
              location: 'location',
              server: 'server1',
            }
          end

          context 'location_add_header template with default params' do
            let(:params) { default_params }

            it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}") }

            it 'doesn\'t add any add_header lines' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}")
                .without_content(%r{add_header})
            end
          end

          context 'location_add_header template with add_header parameter containing hash of two headers' do
            let(:params) do
              default_params.merge(
                'add_header' => {
                  'header 1' => 'test value 1',
                  'header 2' => { 'test value 2' => 'tv2' },
                  'header 3' => { '' => '\'test value 3\' tv3' },
                  'header 4' => '{"foo": "bar"}',
                },
              )
            end

            it 'contains 3 add_header lines' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}")
                .with_content(%r{^\s+add_header\s+"header 1"\s+"test value 1";$})
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}")
                .with_content(%r{^\s+add_header\s+"header 2"\s+"test value 2" tv2;$})
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}")
                .with_content(%r{^\s+add_header\s+"header 3"\s+'test value 3' tv3;$})
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}")
                .with_content(%r(^\s+add_header\s+"header 4"\s+"{\\"foo\\": \\"bar\\"}";$))
            end
          end
        end

        describe 'server_location_gzip template content' do
          let :params do
            {
              location: 'location',
              server: 'server1',
              gzip_static: 'on',
            }
          end

          it 'contain gzip_static if set' do
            is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}")
              .with_content(%r{^\s+gzip_static\s+on;$})
          end
        end

        describe 'server_location_directory template content' do
          let :default_params do
            {
              location: 'location',
              www_root: '/var/www/root',
              server: 'server1',
            }
          end

          [
            {
              title: 'should set www_root',
              attr: 'www_root',
              value: '/',
              match: '    root      /;',
            },
            {
              title: 'should set try_file(s)',
              attr: 'try_files',
              value: %w[name1 name2],
              match: '    try_files name1 name2;',
            },
            {
              title: 'should set index_file(s)',
              attr: 'index_files',
              value: %w[name1 name2],
              match: '    index     name1 name2;',
            },
            {
              title: 'should not set index_file(s)',
              attr: 'index_files',
              value: [],
              notmatch: %r{\s+index\s+},
            },
          ].each do |param|
            context "when #{param[:attr]} is #{param[:value]}" do
              let(:params) { default_params.merge(param[:attr].to_sym => param[:value]) }

              it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}") }

              it param[:title] do
                fragment = "server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}"
                matches  = Array(param[:match])

                if matches.all? { |m| m.is_a? Regexp }
                  matches.each { |item| is_expected.to contain_concat__fragment(fragment).with_content(item) }
                else
                  lines = catalogue.resource('concat::fragment', fragment).send(:parameters)[:content].split("\n")
                  expect(lines & matches).to eq(matches)
                end

                Array(param[:notmatch]).each do |item|
                  is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}").without_content(item)
                end
              end
            end
          end

          context "when autoindex is 'on'" do
            let(:params) { default_params.merge(autoindex: 'on') }

            it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}") }

            it 'sets autoindex' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}")
                .with_content(%r{^ +autoindex\s+on;})
            end
          end

          context 'when autoindex is not set' do
            let(:params) { default_params }

            it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}") }

            it 'does not set autoindex' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}")
                .without_content(%r{^ +autoindex[^;]+;})
            end
          end

          context "when autoindex_localtime is 'on'" do
            let(:params) { default_params.merge(autoindex_localtime: 'on') }

            it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}") }

            it 'sets autoindex_localtime' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}")
                .with_content(%r{^ +autoindex_localtime\s+on;})
            end
          end

          context 'when autoindex_localtime is not set' do
            let(:params) { default_params }

            it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}") }

            it 'does not set autoindex_localtime' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}")
                .without_content(%r{^ +autoindex_localtime[^;]+;})
            end
          end
        end

        describe 'server_location_empty template content' do
          [
            {
              title: 'should contain ordered config directives',
              attr: 'location_custom_cfg',
              value: { 'test1' => ['test value 1a', 'test value 1b'], 'test2' => 'test value 2', 'allow' => 'test value 3',
                       'test4' => { 'subtest1' => ['"sub test value1a"', '"sub test value1b"'],
                                    'subtest2' => '"sub test value2"', }, },
              match: [
                '    allow test value 3;',
                '    test1 test value 1a;',
                '    test1 test value 1b;',
                '    test2 test value 2;',
                '    test4 subtest1 "sub test value1a";',
                '    test4 subtest1 "sub test value1b";',
                '    test4 subtest2 "sub test value2";',
              ],
            },
          ].each do |param|
            context "when #{param[:attr]} is #{param[:value]}" do
              let(:default_params) { { location: 'location', location_custom_cfg: { 'test1' => 'value1' }, server: 'server1' } }
              let(:params) { default_params.merge(param[:attr].to_sym => param[:value]) }

              it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}") }

              it param[:title] do
                fragment = "server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}"
                matches  = Array(param[:match])

                if matches.all? { |m| m.is_a? Regexp }
                  matches.each { |item| is_expected.to contain_concat__fragment(fragment).with_content(item) }
                else
                  lines = catalogue.resource('concat::fragment', fragment).send(:parameters)[:content].split("\n")
                  expect(lines & matches).to eq(matches)
                end

                Array(param[:notmatch]).each do |item|
                  is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}").without_content(item)
                end
              end
            end
          end
        end

        describe 'server_location_grpc template content' do
          let :default_params do
            {
              location: 'location',
              grpc: 'grpcs://localhost:9000',
              server: 'server1',
            }
          end

          context "when grpc is 'value'" do
            let(:params) { default_params.merge(grpc: 'value') }

            it 'set grpc_pass' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}")
                .with_content(%r{\s+grpc_pass\s+value;})
            end
          end
        end

        describe 'server_location_fastcgi template content' do
          let :default_params do
            {
              location: 'location',
              fastcgi: 'localhost:9000',
              server: 'server1',
            }
          end

          [
            {
              title: 'should set www_root',
              attr: 'www_root',
              value: '/',
              match: %r{\s+root\s+/;},
            },
            {
              title: 'should set fastcgi_split_path',
              attr: 'fastcgi_split_path',
              value: 'value',
              match: %r{\s+fastcgi_split_path_info\s+value;},
            },
            {
              title: 'should set try_file(s)',
              attr: 'try_files',
              value: %w[name1 name2],
              match: %r{\s+try_files\s+name1 name2;},
            },
            {
              title: 'should set fastcgi_params',
              attr: 'fastcgi_params',
              value: 'value',
              match: %r{\s+include\s+value;},
            },
            {
              title: 'should set fastcgi_pass',
              attr: 'fastcgi',
              value: 'value',
              match: %r{\s+fastcgi_pass\s+value;},
            },
          ].each do |param|
            context "when #{param[:attr]} is #{param[:value]}" do
              let(:params) { default_params.merge(param[:attr].to_sym => param[:value]) }

              it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}") }

              it param[:title] do
                fragment = "server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}"
                matches  = Array(param[:match])

                if matches.all? { |m| m.is_a? Regexp }
                  matches.each { |item| is_expected.to contain_concat__fragment(fragment).with_content(item) }
                else
                  lines = catalogue.resource('concat::fragment', fragment).send(:parameters)[:content].split("\n")
                  expect(lines & matches).to eq(matches)
                end

                Array(param[:notmatch]).each do |item|
                  is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}").without_content(item)
                end
              end
            end
          end

          context "when fastcgi_script is 'value'" do
            let(:params) { default_params.merge(fastcgi_script: 'value') }

            it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}") }

            it 'sets fastcgi_script' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}")
                .with_content(%r{^ +fastcgi_param\s+SCRIPT_FILENAME\s+value;})
            end
          end

          context 'when fastcgi_script is not set' do
            let(:params) { default_params }

            it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}") }

            it 'does not set fastcgi_script' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}")
                .without_content(%r{^ +fastcgi_param\s+SCRIPT_FILENAME\s+.+?;})
            end
          end

          context "when fastcgi_param is {'CUSTOM_PARAM' => 'value'}" do
            let(:params) { default_params.merge(fastcgi_param: { 'CUSTOM_PARAM' => 'value', 'CUSTOM_PARAM2' => 'value2' }) }

            it 'sets fastcgi_param' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}")
                .with_content(%r{fastcgi_param\s+CUSTOM_PARAM\s+value;})
                .with_content(%r{fastcgi_param\s+CUSTOM_PARAM2\s+value2;})
            end
          end

          context 'when fastcgi_param is {\'HTTP_PROXY\' => ""}' do
            let(:params) { default_params.merge(fastcgi_param: { 'HTTP_PROXY' => '""' }) }

            it 'sets fastcgi_param' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}")
                .with_content(%r{fastcgi_param\s+HTTP_PROXY\s+"";})
            end
          end

          context 'when fastcgi_param is not set' do
            let(:params) { default_params }

            it 'does not set fastcgi_param' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}")
                .without_content(%r{fastcgi_param\s+CUSTOM_PARAM\s+.+?;})
                .without_content(%r{fastcgi_param\s+CUSTOM_PARAM2\s+.+?;})
            end

            it 'does not add comment # Enable custom fastcgi_params' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}")
                .without_content(%r{# Enable custom fastcgi_params\s+})
            end
          end
        end

        describe 'server_location_uwsgi template content' do
          let :default_params do
            {
              location: 'location',
              uwsgi: 'unix:/home/project/uwsgi.socket',
              server: 'server1',
            }
          end

          [
            {
              title: 'should set www_root',
              attr: 'www_root',
              value: '/',
              match: %r{\s+root\s+/;},
            },
            {
              title: 'should set try_file(s)',
              attr: 'try_files',
              value: %w[name1 name2],
              match: %r{\s+try_files\s+name1 name2;},
            },
            {
              title: 'should set uwsgi_params',
              attr: 'uwsgi_params',
              value: 'value',
              match: %r{\s+include\s+value;},
            },
            {
              title: 'should set uwsgi_pass',
              attr: 'uwsgi',
              value: 'value',
              match: %r{\s+uwsgi_pass\s+value;},
            },
            {
              title: 'should set uwsgi_read_timeout',
              attr: 'uwsgi_read_timeout',
              value: '300s',
              match: %r{\s+uwsgi_read_timeout\s+300s;},
            },
          ].each do |param|
            context "when #{param[:attr]} is #{param[:value]}" do
              let(:params) { default_params.merge(param[:attr].to_sym => param[:value]) }

              it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}") }

              it param[:title] do
                fragment = "server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}"
                matches  = Array(param[:match])

                if matches.all? { |m| m.is_a? Regexp }
                  matches.each { |item| is_expected.to contain_concat__fragment(fragment).with_content(item) }
                else
                  lines = catalogue.resource('concat::fragment', fragment).send(:parameters)[:content].split("\n")
                  expect(lines & matches).to eq(matches)
                end

                Array(param[:notmatch]).each do |item|
                  is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}").without_content(item)
                end
              end
            end
          end

          context "when uwsgi_param is {'CUSTOM_PARAM' => 'value'}" do
            let(:params) { default_params.merge(uwsgi_param: { 'CUSTOM_PARAM' => 'value', 'CUSTOM_PARAM2' => 'value2' }) }

            it 'sets uwsgi_param' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}")
                .with_content(%r{uwsgi_param\s+CUSTOM_PARAM\s+value;})
                .with_content(%r{uwsgi_param\s+CUSTOM_PARAM2\s+value2;})
            end
          end

          context 'when uwsgi_param is {\'HTTP_PROXY\' => ""}' do
            let(:params) { default_params.merge(uwsgi_param: { 'HTTP_PROXY' => '""' }) }

            it 'sets uwsgi_param' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}")
                .with_content(%r{uwsgi_param\s+HTTP_PROXY\s+"";})
            end
          end

          context 'when uwsgi_param is not set' do
            let(:params) { default_params }

            it 'does not set uwsgi_param' do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}")
                .without_content(%r{^\s+uwsgi_param\s+})
            end
          end
        end

        describe 'server_location_proxy template content' do
          [
            {
              title: 'should set proxy_redirect',
              attr: 'proxy_redirect',
              value: 'value',
              match: %r{^\s+proxy_redirect\s+value;},
            },
            {
              title: 'should set proxy_redirect array',
              attr: 'proxy_redirect',
              value: %w[value1 value2],
              match: [
                %r{^\s+proxy_redirect\s+value1;},
                %r{^\s+proxy_redirect\s+value2;},
              ],
            },
            {
              title: 'should not set proxy_redirect',
              attr: 'proxy_redirect',
              value: :undef,
              notmatch: %r{proxy_redirect\b},
            },
            {
              title: 'should set proxy_cache',
              attr: 'proxy_cache',
              value: 'value',
              match: %r{^\s+proxy_cache\s+value;},
            },
            {
              title: 'should set proxy_cache_valid when string',
              attr: 'proxy_cache_valid',
              value: 'value',
              match: %r{^\s+proxy_cache_valid\s+value;},
            },
            {
              title: 'should set proxy_cache_valid when array of strings',
              attr: 'proxy_cache_valid',
              value: %w[value1 value2],
              match: [
                %r{^\s+proxy_cache_valid\s+value1;},
                %r{^\s+proxy_cache_valid\s+value2;},
              ],
            },
            {
              title: 'should set proxy_cache_valid when hash',
              attr: 'proxy_cache_valid',
              value: { '200' => '10m', '301 302' => '1m', '404' => '5s' },
              match: [
                %r{^\s+proxy_cache_valid\s+200 10m;},
                %r{^\s+proxy_cache_valid\s+301 302 1m;},
                %r{^\s+proxy_cache_valid\s+404 5s;},
              ],
            },
            {
              title: 'should set proxy_cache_key',
              attr: 'proxy_cache_key',
              value: 'value',
              match: %r{^\s+proxy_cache_key\s+value;},
            },
            {
              title: 'should set proxy_cache_use_stale',
              attr: 'proxy_cache_use_stale',
              value: 'value',
              match: %r{^\s+proxy_cache_use_stale\s+value;},
            },
            {
              title: 'should set proxy_cache_bypass with a string',
              attr: 'proxy_cache_bypass',
              value: '$pragma',
              match: %r{^\s+proxy_cache_bypass\s+\$pragma;},
            },
            {
              title: 'should set proxy_cache_bypass with an array',
              attr: 'proxy_cache_bypass',
              value: [
                '$pragma',
                '$cookie',
              ],
              match: [
                %r{^\s+proxy_cache_bypass\s+\$pragma;},
                %r{^\s+proxy_cache_bypass\s+\$cookie;},
              ],
            },
            {
              title: 'should set proxy_cache_lock with a string',
              attr: 'proxy_cache_lock',
              value: 'on',
              match: %r{^\s+proxy_cache_lock\s+on;},
            },
            {
              title: 'should set proxy_cache_lock with a string',
              attr: 'proxy_cache_lock',
              value: 'off',
              match: %r{^\s+proxy_cache_lock\s+off;},
            },
            {
              title: 'should set proxy_cache_background_update with a string',
              attr: 'proxy_cache_background_update',
              value: 'on',
              match: %r{^\s+proxy_cache_background_update\s+on;},
            },
            {
              title: 'should set proxy_cache_background_update with a string',
              attr: 'proxy_cache_background_update',
              value: 'off',
              match: %r{^\s+proxy_cache_background_update\s+off;},
            },
            {
              title: 'should set proxy_cache_convert_head with a string',
              attr: 'proxy_cache_convert_head',
              value: 'on',
              match: %r{^\s+proxy_cache_convert_head\s+on;},
            },
            {
              title: 'should set proxy_cache_convert_head with a string',
              attr: 'proxy_cache_convert_head',
              value: 'off',
              match: %r{^\s+proxy_cache_convert_head\s+off;},
            },
            {
              title: 'should set proxy_pass',
              attr: 'proxy',
              value: 'value',
              match: %r{^\s+proxy_pass\s+value;},
            },
            {
              title: 'should set proxy_read_timeout',
              attr: 'proxy_read_timeout',
              value: '20m',
              match: %r{\s+proxy_read_timeout\s+20m;},
            },
            {
              title: 'should set proxy_connect_timeout',
              attr: 'proxy_connect_timeout',
              value: 10,
              match: %r{\s+proxy_connect_timeout\s+10;},
            },
            {
              title: 'should set proxy headers',
              attr: 'proxy_set_header',
              value: ['X-TestHeader1 value1', 'X-TestHeader2 value2'],
              match: [
                %r{^\s+proxy_set_header\s+X-TestHeader1 value1;},
                %r{^\s+proxy_set_header\s+X-TestHeader2 value2;},
              ],
            },
            {
              title: 'should hide proxy headers',
              attr: 'proxy_hide_header',
              value: ['X-TestHeader1 value1', 'X-TestHeader2 value2'],
              match: [
                %r{^\s+proxy_hide_header\s+X-TestHeader1 value1;},
                %r{^\s+proxy_hide_header\s+X-TestHeader2 value2;},
              ],
            },
            {
              title: 'should pass proxy headers',
              attr: 'proxy_pass_header',
              value: ['X-TestHeader1 value1', 'X-TestHeader2 value2'],
              match: [
                %r{^\s+proxy_pass_header\s+X-TestHeader1 value1;},
                %r{^\s+proxy_pass_header\s+X-TestHeader2 value2;},
              ],
            },
            {
              title: 'should set proxy_http_version',
              attr: 'proxy_http_version',
              value: 'value',
              match: %r{\s+proxy_http_version\s+value;},
            },
            {
              title: 'should set proxy_method',
              attr: 'proxy_method',
              value: 'value',
              match: %r{\s+proxy_method\s+value;},
            },
            {
              title: 'should set proxy_set_body',
              attr: 'proxy_set_body',
              value: 'value',
              match: %r{\s+proxy_set_body\s+value;},
            },
            {
              title: 'should set proxy_buffering',
              attr: 'proxy_buffering',
              value: 'on',
              match: %r{\s+proxy_buffering\s+on;},
            },
            {
              title: 'should set proxy_request_buffering',
              attr: 'proxy_request_buffering',
              value: 'on',
              match: %r{\s+proxy_request_buffering\s+on;},
            },
            {
              title: 'should set proxy_max_temp_file_size',
              attr: 'proxy_max_temp_file_size',
              value: '1024m',
              match: %r{\s+proxy_max_temp_file_size\s+1024m;},
            },
            {
              title: 'should set proxy_busy_buffers_size',
              attr: 'proxy_busy_buffers_size',
              value: '16k',
              match: %r{\s+proxy_busy_buffers_size\s+16k;},
            },
            {
              title: 'should set proxy_cookie_domain',
              attr: 'proxy_cookie_domain',
              value: 'value',
              match: %r{^\s+proxy_cookie_domain\s+value;},
            },
            {
              title: 'should not set proxy_cookie_domain',
              attr: 'proxy_cookie_domain',
              value: :undef,
              notmatch: %r{proxy_cookie_domain\b},
            },
          ].each do |param|
            context "when #{param[:attr]} is #{param[:value]}" do
              let(:default_params) { { location: 'location', proxy: 'proxy_value', server: 'server1' } }
              let(:params) { default_params.merge(param[:attr].to_sym => param[:value]) }

              it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}") }

              it param[:title] do
                fragment = "server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}"
                matches  = Array(param[:match])

                if matches.all? { |m| m.is_a? Regexp }
                  matches.each { |item| is_expected.to contain_concat__fragment(fragment).with_content(item) }
                else
                  lines = catalogue.resource('concat::fragment', fragment).send(:parameters)[:content].split("\n")
                  expect(lines & matches).to eq(matches)
                end

                Array(param[:notmatch]).each do |item|
                  is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}").without_content(item)
                end
              end
            end
          end

          context 'when proxy_cache_valid is 10m' do
            let :params do
              {
                location: 'location',
                proxy: 'proxy_value',
                server: 'server1',
                proxy_cache: 'true',
                proxy_cache_valid: '10m',
              }
            end

            it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('location')}").with_content(%r{proxy_cache_valid\s+10m;}) }
          end
        end

        describe 'server_location_stub_status template content' do
          let(:params) { { location: 'location', stub_status: true, server: 'server1' } }

          it do
            is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}")
              .with_content(%r{stub_status\s+on})
          end
        end

        context 'attribute resources' do
          context 'when fastcgi => "localhost:9000"' do
            let(:params) { { fastcgi: 'localhost:9000', server: 'server1' } }

            it { is_expected.to contain_file('/etc/nginx/fastcgi.conf').with_mode('0644') }
          end

          context 'when fastcgi_params is non-default' do
            let(:params) do
              {
                location: 'location',
                fastcgi: 'localhost:9000',
                fastcgi_params: '/etc/nginx/mycustomparams',
                server: 'server1',
              }
            end

            it { is_expected.not_to contain_file('/etc/nginx/mycustomparams') }

            it do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}")
                .with_content(%r{include\s+/etc/nginx/mycustomparams;})
            end
          end

          context 'when fastcgi_params is undef' do
            let(:params) do
              {
                location: 'location',
                fastcgi: 'localhost:9000',
                fastcgi_params: nil,
                server: 'server1',
              }
            end

            it { is_expected.not_to contain_file('/etc/nginx/fastcgi.conf') }

            it do
              is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest(params[:location].to_s)}")
                .without_content(%r{include\s+/etc/nginx/fastcgi.conf;})
            end
          end

          context 'when uwsgi => "unix:/home/project/uwsgi.socket"' do
            let(:params) { { uwsgi: 'uwsgi_upstream', server: 'server1' } }

            it { is_expected.to contain_file('/etc/nginx/uwsgi_params') }
          end

          context 'when uwsgi_params is non-default' do
            let(:params) do
              {
                uwsgi: 'uwsgi_upstream',
                uwsgi_params: '/etc/nginx/bogusparams',
                server: 'server1',
              }
            end

            it { is_expected.not_to contain_file('/etc/nginx/uwsgi_params') }
          end

          context 'when ssl_only => true' do
            let(:params) { { ssl_only: true, server: 'server1', www_root: '/' } }

            it { is_expected.not_to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('rspec-test')}") }
          end

          context 'when ssl_only => false' do
            let(:params) { { ssl_only: false, server: 'server1', www_root: '/' } }

            it { is_expected.to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('rspec-test')}") }
          end

          context 'when ssl => true' do
            let(:params) { { ssl: true, server: 'server1', www_root: '/' } }

            it { is_expected.to contain_concat__fragment("server1-800-#{Digest::MD5.hexdigest('rspec-test')}-ssl") }
          end

          context 'when ssl => false' do
            let(:params) { { ssl: false, server: 'server1', www_root: '/' } }

            it { is_expected.not_to contain_concat__fragment("server1-800-#{Digest::MD5.hexdigest('rspec-test')}-ssl") }
          end

          %w[location_custom_cfg_prepend location_custom_cfg_append].each do |param|
            context "when #{param} contains a non-string" do
              let(:params) { { server: 'server1', www_root: '/', param.to_sym => [{ 'foo' => 'bar' }] } }

              it { is_expected.to compile.and_raise_error(%r{parameter '#{param}' variant 2 index 0 expects a String value}) }
            end
          end

          context 'www_root and proxy are set' do
            let :params do
              {
                server: 'server1',
                www_root: '/',
                proxy: 'http://localhost:8000/uri/',
              }
            end

            it { expect { is_expected.to contain_class('nginx::resource::location') }.to raise_error(Puppet::Error, %r{Cannot define both directory and proxy in server1:rspec-test}) }
          end

          context 'when server name is sanitized' do
            let(:title) { 'www.rspec-location.com' }
            let :params do
              {
                server: 'www rspec-server com',
                www_root: '/',
                ssl: true,
              }
            end

            it { is_expected.to contain_concat__fragment("www_rspec-server_com-500-#{Digest::MD5.hexdigest('www.rspec-location.com')}").with_target('/etc/nginx/sites-available/www_rspec-server_com.conf') }
            it { is_expected.to contain_concat__fragment("www_rspec-server_com-800-#{Digest::MD5.hexdigest('www.rspec-location.com')}-ssl").with_target('/etc/nginx/sites-available/www_rspec-server_com.conf') }
          end

          context 'when ensure => absent' do
            let :params do
              {
                server: 'server1',
                www_root: '/',
                ensure: 'absent',
              }
            end

            it { is_expected.not_to contain_concat__fragment("server1-500-#{Digest::MD5.hexdigest('rspec-test')}") }
          end

          context 'when ensure => absent and ssl => true' do
            let :params do
              {
                ssl: true,
                server: 'server1',
                www_root: '/',
                ensure: 'absent',
              }
            end

            it { is_expected.not_to contain_concat__fragment("server1-800-#{Digest::MD5.hexdigest('rspec-test')}-ssl") }
          end
        end
      end
    end
  end
end
