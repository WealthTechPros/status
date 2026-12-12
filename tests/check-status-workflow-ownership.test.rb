require 'fileutils'
require 'open3'
require 'rbconfig'
require 'tmpdir'

checker = File.expand_path('../scripts/check-status-workflow-ownership.rb', __dir__)

def workflow(steps)
  "name: Test\non: push\njobs:\n  test:\n    runs-on: ubuntu-latest\n    steps:\n#{steps}"
end

allowed = workflow(<<~YAML.gsub(/^/, '      '))
  - uses: upptime/uptime-monitor@v1.42.5
    with:
      command: site
  # command: update-template
  - uses: actions/deploy-pages@v4
YAML

folded_command = workflow(<<~YAML.gsub(/^/, '      '))
  - uses: upptime/uptime-monitor@v1.42.5
    with:
      command: >-
        update-template
YAML

inline_command = workflow("      - {uses: 'upptime/uptime-monitor@v1.42.5', with: {command: 'update-template'}}\n")
legacy_publisher = workflow("      - uses: peaceiris/actions-gh-pages@v4\n")
alternate_publisher = workflow("      - uses: JamesIves/github-pages-deploy-action@v4\n")

cases = [
  ['owned workflows', 'custom.yml', allowed, nil],
  ['reserved workflow filename', 'setup.yaml', allowed, 'reserved Upptime workflow'],
  ['folded template command', 'renamed.yml', folded_command, 'template update command'],
  ['inline template command', 'renamed.yml', inline_command, 'template update command'],
  ['legacy branch publisher', 'renamed.yml', legacy_publisher, 'legacy Pages publishing action'],
  ['alternate branch publisher', 'renamed.yml', alternate_publisher, 'legacy Pages publishing action'],
  ['malformed YAML', 'malformed.yml', "jobs: [\n", 'could not inspect workflow']
]

cases.each do |name, filename, content, error|
  Dir.mktmpdir do |dir|
    workflows = File.join(dir, '.github', 'workflows')
    FileUtils.mkdir_p(workflows)
    File.write(File.join(workflows, filename), content)
    _, output, status = Open3.capture3(RbConfig.ruby, checker, chdir: dir)
    passed = error ? !status.success? && output.include?(error) : status.success?
    abort "#{name}: unexpected checker result\n#{output}" unless passed
  end
end

puts "#{cases.length} workflow ownership checks passed"
