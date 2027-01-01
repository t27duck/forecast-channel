require "application_system_test_case"

# A bar button turns blue while it's pressed and has to go back to silver
# afterwards — including when pressing it is what left the page.
class PressTest < ApplicationSystemTestCase
  setup do
    choose_location(locations(:berlin)) # forecasts are gated on having one
    visit location_path(locations(:berlin))
    assert_selector ".wii[data-active-panel=current]", wait: 10
  end

  # Leaving mid-dip used to put the pressed class in Turbo's snapshot, and the
  # restored copy has no listener waiting to take it off again.
  test "coming back to a screen doesn't find the button that left it still pressed" do
    # Hold the dip open, so the page is certain to be cached in the middle of it.
    execute_script(<<~JS)
      document.head.insertAdjacentHTML("beforeend", "<style>.is-pressed { animation-duration: 60s !important }</style>")
    JS
    click_link "Settings"
    assert_selector ".settings", wait: 5

    page.go_back
    assert_selector ".wii", wait: 5
    assert_no_selector ".is-pressed", wait: 0
  end

  # A touchscreen leaves :hover on whatever was tapped last.
  test "a tapped button doesn't stay lit on a touchscreen" do
    with_touchscreen do
      tap_on "[data-forecast-target=nextControl]"
      assert_selector ".wii[data-active-panel=today]"
      assert_no_selector ".is-pressed"

      assert_equal "none", background_of("[data-forecast-target=nextControl]")
    end
  end

  test "a mouse still lights the button it's over" do
    find("[data-forecast-target=nextControl]").hover
    assert_match(/gradient/, background_of("[data-forecast-target=nextControl]"))
  end

  private

  def with_touchscreen
    emulate_touch(true)
    assert evaluate_script("matchMedia('(hover: none)').matches"), "expected a device that can't hover"
    yield
  ensure
    emulate_touch(false)
  end

  def emulate_touch(enabled)
    browser = page.driver.browser
    browser.execute_cdp("Emulation.setTouchEmulationEnabled", enabled: enabled)
    if enabled
      browser.execute_cdp("Emulation.setDeviceMetricsOverride", width: 412, height: 839, deviceScaleFactor: 1, mobile: true)
    else
      browser.execute_cdp("Emulation.clearDeviceMetricsOverride")
    end
  end

  def tap_on(selector)
    finger = Selenium::WebDriver::Interactions.pointer(:touch, name: "finger")
    page.driver.browser.action(devices: [ finger ])
      .move_to(find(selector).native, device: finger.name)
      .pointer_down(:left, device: finger.name)
      .pointer_up(:left, device: finger.name)
      .perform
  end

  def background_of(selector)
    evaluate_script("getComputedStyle(document.querySelector(#{selector.to_json})).backgroundImage")
  end
end
