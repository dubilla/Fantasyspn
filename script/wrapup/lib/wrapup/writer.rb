require "open3"
require "shellwords"
require "tmpdir"

module Wrapup
  class Writer
    class Error < StandardError; end

    def initialize(command:, guide:, examples:, timeout: 15 * 60)
      @command = Shellwords.split(command)
      @guide = guide
      @examples = examples
      @timeout = timeout
    end

    def draft(facts)
      run(<<~PROMPT)
        #{@guide}

        #{examples_block}
        # Facts sheet for week #{facts['week']}

        ```json
        #{JSON.pretty_generate(facts)}
        ```
      PROMPT
    end

    def revise(facts, draft, unverified)
      run(<<~PROMPT)
        #{@guide}

        # Facts sheet for week #{facts['week']}

        ```json
        #{JSON.pretty_generate(facts)}
        ```

        # Your draft

        #{draft}

        # Fix

        These numbers in the draft aren't in the facts sheet: #{unverified.join(', ')}. Rewrite the draft so every number comes from the facts sheet, changing nothing else. Return only the wrapup.
      PROMPT
    end

    private

    def examples_block
      return "" if @examples.empty?

      "# Example wrapups from past seasons (for voice and format only; their facts are out of date)\n\n" +
        @examples.map { |name, text| "## #{name}\n\n#{text.strip}\n" }.join("\n") + "\n"
    end

    def run(prompt)
      Open3.popen3(*@command, chdir: Dir.tmpdir, pgroup: true) do |stdin, stdout, stderr, wait|
        out = reader(stdout)
        err = reader(stderr)
        Thread.new do
          stdin.write(prompt)
        rescue Errno::EPIPE, IOError
          nil
        ensure
          stdin.close unless stdin.closed?
        end

        unless wait.join(@timeout)
          stop(wait.pid)
          raise Error, "LLM command timed out after #{@timeout} seconds"
        end
        status = wait.value
        stop(wait.pid) unless out.join(10) && err.join(1)

        unless status.success?
          raise Error, "LLM command failed (#{status.exitstatus || "signal #{status.termsig}"}): #{err.value.to_s.strip[0, 300]}"
        end

        text = out.value.to_s.strip
        raise Error, "LLM command returned nothing" if text.empty?

        text
      end
    rescue Errno::ENOENT => e
      raise Error, "LLM command not found: #{e.message}"
    end

    def reader(io)
      Thread.new do
        io.read
      rescue IOError
        ""
      end
    end

    def stop(pid)
      signal(pid, "TERM")
      20.times do
        return unless alive?(pid)

        sleep 0.25
      end
      signal(pid, "KILL")
    end

    def signal(pid, name)
      Process.kill(name, -pid)
    rescue Errno::ESRCH, Errno::EPERM
      nil
    end

    def alive?(pid)
      Process.kill(0, -pid)
      true
    rescue Errno::ESRCH, Errno::EPERM
      false
    end
  end
end
