# Chrome 158 rejects the wildcard origin Capybara 3.40.0 sends from
# ChromeDriver#reset! — `Storage.clearDataForOrigin(origin: "*")` now fails with
# "invalid argument: * is not a valid URL" — so every system test errors in
# teardown, and the cookies and localStorage it meant to clear survive into the
# next test.
#
# Mirrors the fix proposed upstream (teamcapybara/capybara#2865, PR #2868): try
# the wildcard first, and only when Chrome refuses it clear every cookie and the
# localStorage of the page being reset. One origin is enough here — the suite
# only ever visits the app under test. reset! navigates to about:blank before
# that call, so the origin is read on the way in.
#
# Delete this file (and its require) once a Capybara release ships the fix.
require "capybara/selenium/driver"

module CapybaraChromeResetPatch
  def reset!
    @origin_before_reset = current_origin
    super
  ensure
    @origin_before_reset = nil
  end

  private
    def execute_cdp(cmd, params = {})
      super
    rescue Selenium::WebDriver::Error::InvalidArgumentError
      raise unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

      super("Network.clearBrowserCookies")
      if @origin_before_reset && params[:storageTypes].include?("local_storage")
        super(cmd, origin: @origin_before_reset, storageTypes: "local_storage")
      end
    end

    def current_origin
      origin = URI(current_url).origin
      origin if origin.start_with?("http")
    rescue StandardError
      nil
    end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraChromeResetPatch)
