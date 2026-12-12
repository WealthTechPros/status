require 'yaml'

reserved_filenames = %w[setup site update-template]
legacy_publishers = %w[peaceiris/actions-gh-pages jamesives/github-pages-deploy-action]
workflow_files = Dir.glob('.github/workflows/*.{yml,yaml}').sort
abort 'No status workflow files found' if workflow_files.empty?

errors = []

workflow_files.each do |path|
  if reserved_filenames.include?(File.basename(path, File.extname(path)))
    errors << "#{path}: reserved Upptime workflow returned"
    next
  end

  begin
    workflow = YAML.safe_load_file(path, aliases: true)
    jobs = workflow.is_a?(Hash) ? workflow['jobs'] : nil
    unless jobs.is_a?(Hash)
      errors << "#{path}: expected a workflow jobs mapping"
      next
    end

    jobs.each do |job_id, job|
      Array(job['steps']).each_with_index do |step, index|
        location = "#{path}: jobs.#{job_id}.steps[#{index}]"
        action = step['uses'].to_s.split('@', 2).first.to_s.strip.downcase
        literal_command = step.dig('with', 'command')
        if legacy_publishers.include?(action)
          errors << "#{location}: legacy Pages publishing action"
        end
        if literal_command.is_a?(String) && literal_command.strip.casecmp?('update-template')
          errors << "#{location}: literal Upptime template update command"
        end
      end
    end
  rescue Psych::Exception, SystemCallError, TypeError, NoMethodError => error
    errors << "#{path}: could not inspect workflow (#{error.class})"
  end
end

abort errors.join("\n") unless errors.empty?
