# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "tmpdir"

module Tide
  module CaptureScreenshots
    BUNDLE_ID = "ru.pukhanov.Tide"
    RUNTIME = "com.apple.CoreSimulator.SimRuntime.iOS-27-3"
    IPHONE_TYPE = "com.apple.CoreSimulator.SimDeviceType.iPhone-17"
    DUO_TYPE = "com.apple.CoreSimulator.SimDeviceType.iPhone-Duo"

    LOCALES = {
      "en-US" => { languages: "en", locale: "en_US", apple_languages: "(en)", settings: ["Settings", "Настройки"], ninety: ["90 days", "90 дней"] },
      "ru" => { languages: "ru", locale: "ru_RU", apple_languages: "(ru)", settings: ["Настройки", "Settings"], ninety: ["90 дней", "90 days"] }
    }.freeze

    IPHONE_SCENES = [
      { file: "01-Journal.png", appearance: "light", script: :journal },
      { file: "02-Daily-Check-In.png", appearance: "light", script: :check_in },
      { file: "03-Insights-and-History.png", appearance: "dark", script: :history },
      { file: "04-90-Day-Trends.png", appearance: "dark", script: :trends },
      { file: "05-Shortcuts-Review.png", appearance: "light", script: :prepare },
      { file: "06-Sleep-Duration.png", appearance: "light", script: :sleep },
      { file: "07-Medication-List.png", appearance: "dark", script: :medications },
      { file: "08-Reminders-Health-and-Export.png", appearance: "light", script: :settings },
      { file: "09-Widget.png", appearance: "light", script: :widget }
    ].freeze

    DUO_SCENES = [
      { file: "01-Unfolded-Journal.png", appearance: "light", fold: :open, script: :journal },
      { file: "02-Folded-Daily-Check-In.png", appearance: "light", fold: :close, script: :check_in },
      { file: "03-Unfolded-90-Day-Trends.png", appearance: "dark", fold: :open, script: :trends },
      { file: "04-Folded-Insights-and-History.png", appearance: "dark", fold: :close, script: :history },
      { file: "05-Unfolded-Shortcuts-Review.png", appearance: "dark", fold: :open, script: :prepare },
      { file: "06-Folded-Medication-List.png", appearance: "dark", fold: :close, script: :medications },
      { file: "07-Folded-Reminders-Health-and-Export.png", appearance: "light", fold: :close, script: :settings }
    ].freeze

    EXPECTED = {
      "01-Journal.png" => [1206, 2622],
      "02-Daily-Check-In.png" => [1206, 2622],
      "03-Insights-and-History.png" => [1206, 2622],
      "04-90-Day-Trends.png" => [1206, 2622],
      "05-Shortcuts-Review.png" => [1206, 2622],
      "06-Sleep-Duration.png" => [1206, 2622],
      "07-Medication-List.png" => [1206, 2622],
      "08-Reminders-Health-and-Export.png" => [1206, 2622],
      "09-Widget.png" => [1206, 2622],
      "01-Unfolded-Journal.png" => [[2007, 2853], [2853, 2007]],
      "02-Folded-Daily-Check-In.png" => [[1398, 2034], [2034, 1398]],
      "03-Unfolded-90-Day-Trends.png" => [[2007, 2853], [2853, 2007]],
      "04-Folded-Insights-and-History.png" => [[1398, 2034], [2034, 1398]],
      "05-Unfolded-Shortcuts-Review.png" => [[2007, 2853], [2853, 2007]],
      "06-Folded-Medication-List.png" => [[1398, 2034], [2034, 1398]],
      "07-Folded-Reminders-Health-and-Export.png" => [[1398, 2034], [2034, 1398]]
    }.freeze

    module_function

    def run
      repo = File.expand_path("..", __dir__)
      work = Dir.mktmpdir("tide-capture-screenshots")
      output = File.join(work, "screenshots")
      FileUtils.mkdir_p(output)
      simulators = []

      succeeded = false
      begin
        app = build_app(repo, work)
        LOCALES.each_key do |locale|
          iphone = create_simulator("Tide Capture #{locale} iPhone 17", IPHONE_TYPE)
          simulators << iphone
          duo = create_simulator("Tide Capture #{locale} iPhone Duo", DUO_TYPE)
          simulators << duo
          capture_device(repo: repo, work: work, output: output, app: app, udid: iphone, locale: locale, scenes: IPHONE_SCENES, duo: false)
          capture_device(repo: repo, work: work, output: output, app: app, udid: duo, locale: locale, scenes: DUO_SCENES, duo: true)
        end
        validate!(output)
        install_into_repo(repo, output)
        succeeded = true
        FastlaneCore::UI.success("Wrote App Store screenshots to fastlane/screenshots/{en-US,ru}/")
      ensure
        simulators.each { |udid| destroy_simulator(udid) }
        if succeeded
          FileUtils.rm_rf(work)
        else
          FastlaneCore::UI.important("Capture scratch kept at #{work}")
        end
      end
    end

    def build_app(repo, work)
      derived = File.join(work, "derived-app")
      shell("xcodebuild", "-project", File.join(repo, "Tide.xcodeproj"), "-scheme", "Tide",
          "-destination", "generic/platform=iOS Simulator", "-configuration", "Debug",
          "-derivedDataPath", derived, "build")
      app = File.join(derived, "Build/Products/Debug-iphonesimulator/Tide.app")
      FastlaneCore::UI.user_error!("Tide.app was not produced") unless File.directory?(app)
      app
    end

    def capture_device(repo:, work:, output:, app:, udid:, locale:, scenes:, duo:)
      locale_dir = File.join(output, locale)
      FileUtils.mkdir_p(locale_dir)
      boot_simulator(udid)
      set_language(udid, locale)
      shell("xcrun", "simctl", "install", udid, app)

      scenes.each do |scene|
        capture_scene(repo: repo, work: work, locale_dir: locale_dir, udid: udid, locale: locale, scene: scene, duo: duo)
      end
    end

    def capture_scene(repo:, work:, locale_dir:, udid:, locale:, scene:, duo:)
      handshake = File.join(work, "handshake-#{locale}-#{scene[:file]}")
      FileUtils.rm_rf(handshake)
      FileUtils.mkdir_p(handshake)
      shell("xcrun", "simctl", "ui", udid, "appearance", scene[:appearance])
      override_status_bar(udid)

      args = ["--screenshot-check-ins"]
      args << "--screenshot-prepare" if scene[:script] == :prepare
      locale_info = LOCALES.fetch(locale)
      launch = ["xcrun", "simctl", "launch", "--terminate-running-process", udid, BUNDLE_ID,
                "-AppleLanguages", locale_info[:apple_languages], "-AppleLocale", locale_info[:locale], *args]
      shell(*launch)
      sleep 2

      script_path = File.join(handshake, "scene.drive")
      File.write(script_path, drive_script(scene, locale_info, duo))
      destination = File.join(locale_dir, scene[:file])
      display = duo ? (scene[:fold] == :open ? "3" : "1") : nil

      env = {
        "TEST_RUNNER_TIDE_CAPTURE_SCRIPT" => script_path,
        "TEST_RUNNER_TIDE_CAPTURE_HANDSHAKE" => handshake
      }
      log_path = File.join(handshake, "xcodebuild.log")
      pid = spawn(env, "xcodebuild", "-project", File.join(repo, "fastlane/capture/TideCapture.xcodeproj"),
                  "-scheme", "TideCapture", "-destination", "platform=iOS Simulator,id=#{udid}",
                  "-derivedDataPath", File.join(work, "derived-harness"),
                  "-parallel-testing-enabled", "NO", "test", out: log_path, err: [:child, :out])

      begin
        wait_for_capture(handshake, scene[:file], pid, log_path)
        override_status_bar(udid)
        sleep 0.5
        screenshot(udid, destination, display)
        File.write(File.join(handshake, "#{scene[:file]}.done"), "done")
        _pid, status = Process.wait2(pid)
        pid = nil
        unless status.success?
          FastlaneCore::UI.user_error!("Capture driver failed for #{locale} #{scene[:file]}\n#{File.read(log_path)}")
        end
      ensure
        if pid
          Process.kill("TERM", pid) rescue nil
          Process.wait(pid) rescue nil
        end
      end
    end

    def drive_script(scene, locale_info, duo)
      fold = if duo
               scene[:fold] == :open ? "hinge-open" : "hinge-close"
             end
      lines = []
      lines << fold if fold
      case scene[:script]
      when :journal
        lines += ['activate', 'wait-id today-check-in 20', "capture #{scene[:file]}"]
      when :check_in
        lines += ['activate', 'wait-id today-check-in 20', 'tap-id today-check-in', 'wait-id check-in-save 10', "capture #{scene[:file]}"]
      when :history
        lines += ['activate', 'wait-id today-check-in 20', 'swipe-up-until-id history-month', "capture #{scene[:file]}"]
      when :trends
        ninety = locale_info[:ninety].map { |label| %("#{label}") }.join(" ")
        lines += ['activate', 'wait-id today-check-in 20', "tap-label #{ninety}", 'wait-id trend-metrics 10', "capture #{scene[:file]}"]
      when :prepare
        lines += ['activate', 'wait-id check-in-prefill 20', "capture #{scene[:file]}"]
      when :sleep
        lines += ['activate', 'wait-id today-check-in 20', 'tap-id today-check-in', 'wait-id sleep-manual 10', 'tap-id sleep-manual', 'wait-id sleep-apply 10', "capture #{scene[:file]}"]
      when :medications
        lines += ['activate', 'wait-id today-check-in 20', 'tap-id today-check-in', 'wait-id medication-edit-list 10', 'tap-id medication-edit-list', 'wait-id medication-add 10', "capture #{scene[:file]}"]
      when :settings
        settings = locale_info[:settings].map { |label| %("#{label}") }.join(" ")
        lines += ['activate', 'wait-id today-check-in 20', "tap-label #{settings}", 'wait-id settings 10', "capture #{scene[:file]}"]
      when :widget
        lines += ['activate', 'wait-id today-check-in 20', 'widget-preview', "capture #{scene[:file]}"]
      else
        FastlaneCore::UI.user_error!("Unknown scene #{scene[:script]}")
      end
      lines.join("\n") + "\n"
    end

    def wait_for_capture(handshake, name, pid, log_path)
      ready = File.join(handshake, "#{name}.ready")
      deadline = Time.now + 180
      until File.file?(ready)
        if wait_pid_nonblock(pid)
          FastlaneCore::UI.user_error!("Capture driver exited before #{name}\n#{File.read(log_path)}")
        end
        FastlaneCore::UI.user_error!("Timed out waiting to capture #{name}\n#{File.read(log_path)}") if Time.now > deadline
        sleep 0.2
      end
    end

    def wait_pid_nonblock(pid)
      Process.wait(pid, Process::WNOHANG)
    rescue Errno::ECHILD
      true
    end

    def screenshot(udid, path, display)
      command = ["xcrun", "simctl", "io", udid, "screenshot"]
      command += ["--display", resolve_display(udid, display)] if display
      command << path
      shell(*command)
    end

    def resolve_display(udid, role)
      stdout, status = Open3.capture2("xcrun", "simctl", "io", udid, "enumerate")
      FastlaneCore::UI.user_error!("Could not list displays for #{udid}") unless status.success?
      current = nil
      matches = []
      stdout.each_line do |line|
        current = Regexp.last_match(1) if line =~ /Screen ID:\s+(\d+)/
        next unless current && line =~ /Pixel Size:\s+\{(\d+),\s*(\d+)\}/
        width = Regexp.last_match(1).to_i
        height = Regexp.last_match(2).to_i
        folded = [[1398, 2034], [2034, 1398]].include?([width, height])
        unfolded = [[2007, 2853], [2853, 2007]].include?([width, height])
        matches << current if (role == "1" && folded) || (role == "3" && unfolded)
        current = nil
      end
      FastlaneCore::UI.user_error!("No #{role == '1' ? 'folded' : 'unfolded'} display on #{udid}") if matches.empty?
      matches.first
    end

    def validate!(output)
      LOCALES.each_key do |locale|
        expected_files = (IPHONE_SCENES + DUO_SCENES).map { |scene| scene[:file] }
        expected_files.each do |name|
          path = File.join(output, locale, name)
          FastlaneCore::UI.user_error!("Missing #{locale}/#{name}") unless File.file?(path)
          width, height = png_size(path)
          allowed = Array(EXPECTED.fetch(name))
          allowed = [allowed] if allowed.first.is_a?(Integer)
          unless allowed.include?([width, height])
            FastlaneCore::UI.user_error!("#{locale}/#{name} is #{width}x#{height}, expected #{allowed.inspect}")
          end
        end
      end
    end

    def png_size(path)
      File.open(path, "rb") do |file|
        header = file.read(24)
        FastlaneCore::UI.user_error!("#{path} is not a PNG") unless header && header.byteslice(0, 8) == "\x89PNG\r\n\x1A\n".b
        header.byteslice(16, 8).unpack("NN")
      end
    end

    def install_into_repo(repo, output)
      LOCALES.each_key do |locale|
        destination = File.join(repo, "fastlane/screenshots", locale)
        FileUtils.mkdir_p(destination)
        Dir[File.join(destination, "*.png")].each { |path| FileUtils.rm_f(path) }
        Dir[File.join(output, locale, "*.png")].each do |path|
          FileUtils.cp(path, File.join(destination, File.basename(path)))
        end
      end
    end

    def create_simulator(name, device_type)
      stdout, status = Open3.capture2("xcrun", "simctl", "create", name, device_type, RUNTIME)
      FastlaneCore::UI.user_error!("Could not create simulator #{name}") unless status.success?
      stdout.strip
    end

    def boot_simulator(udid)
      shell("xcrun", "simctl", "boot", udid)
      shell("xcrun", "simctl", "bootstatus", udid, "-b")
    end

    def set_language(udid, locale)
      info = LOCALES.fetch(locale)
      shell("xcrun", "simctl", "spawn", udid, "defaults", "write", "-g", "AppleLanguages", "-array", info[:languages])
      shell("xcrun", "simctl", "spawn", udid, "defaults", "write", "-g", "AppleLocale", info[:locale])
      shell("xcrun", "simctl", "shutdown", udid)
      boot_simulator(udid)
    end

    def override_status_bar(udid)
      shell("xcrun", "simctl", "status_bar", udid, "override",
          "--time", "9:41", "--dataNetwork", "wifi", "--wifiMode", "active", "--wifiBars", "3",
          "--cellularMode", "active", "--cellularBars", "4", "--batteryState", "charged", "--batteryLevel", "100")
    end

    def destroy_simulator(udid)
      5.times do
        system("xcrun", "simctl", "terminate", udid, BUNDLE_ID, out: File::NULL, err: File::NULL)
        system("xcrun", "simctl", "shutdown", udid, out: File::NULL, err: File::NULL)
        system("xcrun", "simctl", "delete", udid, out: File::NULL, err: File::NULL)
        break unless simulator_exists?(udid)
        sleep 1
      end
    end

    def simulator_exists?(udid)
      stdout, status = Open3.capture2("xcrun", "simctl", "list", "devices", "-j")
      return true unless status.success?
      JSON.parse(stdout).fetch("devices").values.flatten.any? { |device| device["udid"] == udid }
    end

    def shell(*command)
      FastlaneCore::UI.command(command.join(" "))
      stdout, stderr, status = Open3.capture3(*command)
      FastlaneCore::UI.command_output(stdout) unless stdout.to_s.strip.empty?
      return stdout if status.success?

      FastlaneCore::UI.command_output(stderr) unless stderr.to_s.strip.empty?
      FastlaneCore::UI.user_error!("Command failed: #{command.join(' ')}")
    end
  end
end
