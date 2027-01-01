require "application_system_test_case"

# The panels are a fixed frame, so anything that doesn't fit is silently clipped
# by `overflow: hidden` rather than scrolling into reach — you only find out by
# looking. These measure instead. See the stylesheet's "Sizing" and "Phone
# layouts" notes.
class ForecastMobileTest < ApplicationSystemTestCase
  PIXEL_10A = [ 412, 839 ].freeze # in Chrome, under its toolbar
  PIXEL_10A_SIDEWAYS = [ 923, 360 ].freeze
  NARROW_PHONE = [ 360, 740 ].freeze
  SHORT_PHONE = [ 375, 640 ].freeze

  setup do
    choose_location(locations(:berlin)) # forecasts are gated on having one
    # Long names, three-digit readings and the longest condition are what
    # actually overflow.
    day = {
      "high" => 42, "low" => -28, "apparent_high" => 42, "apparent_low" => -33,
      "condition_code" => 99, "condition_label" => "Thunderstorm with heavy hail",
      "wind_speed" => 40, "wind_direction" => 200,
      "sunrise" => "2026-08-06T10:48", "sunset" => "2026-08-06T22:52"
    }
    @location = Location.create!(
      name: "Wolverhampton", latitude: 39.7, longitude: -86.1, timezone: "UTC",
      current_temperature: -28.4, current_apparent_temperature: -33.0,
      current_humidity: 100, current_precipitation_probability: 100,
      current_condition_code: 99, current_condition_label: "Thunderstorm with heavy hail",
      current_wind_speed: 40.0, current_wind_direction: 200,
      uv_index: 11.0, uv_label: "Extreme",
      air_quality_index: 155, air_quality_label: "Unhealthy", air_quality_pm2_5: 12.4,
      weather_refreshed_at: Time.utc(2026, 8, 6, 22, 36),
      today_forecast: day.merge("date" => "2026-08-06"),
      tomorrow_forecast: day.merge("date" => "2026-08-07"),
      five_day_forecast: (0..4).map { |offset| day.merge("date" => (Date.new(2026, 8, 6) + offset).to_s) },
      hourly_windows: %w[today tomorrow].product(%w[overnight morning afternoon evening]).map { |name, window|
        { "day" => name, "window" => window, "condition_code" => 99,
          "condition_label" => "Thunderstorm with heavy hail" }
      }
    )
  end

  # The driver's window is shared by every test in the process, so put it back.
  teardown { page.driver.browser.manage.window.resize_to(*SCREEN_SIZE) }

  {
    "a Pixel 10a" => PIXEL_10A,
    "a Pixel 10a on its side" => PIXEL_10A_SIDEWAYS,
    "a narrow phone" => NARROW_PHONE,
    "a short phone" => SHORT_PHONE
  }.each do |device, size|
    test "nothing on any panel spills outside #{device}" do
      open_forecast_at(*size)

      # Walk the whole stack from the top, so the header is measured carrying
      # each panel's title — "5-Day Forecast" is much wider than "Current".
      3.times { find("body").send_keys(:up) }

      ForecastsHelper::PANELS.each_with_index do |panel, index|
        find("body").send_keys(:down) unless index.zero?
        assert_selector ".wii[data-active-panel=#{panel[:key]}]"
        assert_everything_fits panel[:key], panel[:title]
      end

      # Never on screen here, but it must not reach up into the 5-Day panel.
      assert_everything_fits "credits", "Credits"
    end

    test "the 6-hour breakdown fits #{device}" do
      open_forecast_at(*size)
      find("body").send_keys(:down)
      assert_selector ".wii[data-active-panel=today]"
      execute_script("document.getElementById('sixhour_today').click()")
      assert_selector ".wii-sixhour-zone.is-open"

      assert_everything_fits "today", "The 6-hour breakdown"
    end
  end

  test "an upright phone stacks the reading under its icon and offers the breakdown" do
    open_forecast_at(*PIXEL_10A)

    icon_bottom, reading_top = evaluate_script(<<~JS)
      [ document.querySelector("#panel_current .weather-icon").getBoundingClientRect().bottom,
        document.querySelector("#panel_current .wii-temp").getBoundingClientRect().top ]
    JS
    assert_operator icon_bottom, :<=, reading_top

    find("body").send_keys(:down)
    assert_selector "#panel_today .wii-sixhour-hint", text: "Tap for 6-hour weather"
  end

  test "the 5-Day icons sit centred over their temperatures on a phone held sideways" do
    open_forecast_at(*PIXEL_10A_SIDEWAYS)

    offsets = evaluate_script(<<~JS)
      [ ...document.querySelectorAll(".wii-day") ].map((day) => {
        const centre = (selector) => {
          const box = day.querySelector(selector).getBoundingClientRect()
          return box.left + box.width / 2
        }
        return Math.abs(centre(".weather-icon") - centre(".wii-day__high"))
      })
    JS
    assert_equal 5, offsets.size
    assert_operator offsets.max, :<=, 1
  end

  private

  def open_forecast_at(width, height)
    resize_viewport_to(width, height)
    visit location_path(@location)
    assert_selector ".wii[data-active-panel=current]", wait: 10
  end

  def assert_everything_fits(key, name)
    assert_empty overflowing_elements(key), "#{name} spills outside its panel"
    assert_empty clipped_text(key), "#{name} has text wider than the box it sits in"
    assert_empty overlapping_blocks(key), "#{name} has blocks on top of each other"
  end

  # Elements reaching past any edge of their own panel, or chrome past the sides
  # of the screen. Relative to the panel, so it holds mid-slide. Shapes inside an
  # icon are skipped; the <svg> itself is what has to fit.
  def overflowing_elements(key)
    evaluate_script(<<~JS)
      (() => {
        const describe = (el) => `${el.tagName.toLowerCase()}.${el.getAttribute("class")}`
        const outside = (box, edge) => box.width > 0 && (box.left < edge.left - 1 || box.right > edge.right + 1 ||
          box.top < edge.top - 1 || box.bottom > edge.bottom + 1)
        const panel = document.getElementById("panel_#{key}")
        const edge = panel.getBoundingClientRect()
        const screen = { left: 0, right: document.documentElement.clientWidth, top: 0, bottom: innerHeight }
        const inPanel = [ ...panel.querySelectorAll("*:not(svg *)") ]
          .filter((el) => outside(el.getBoundingClientRect(), edge))
        const inChrome = [ ...document.querySelectorAll(".wii-top *, .wii-header *, .wii-bottom *, .wii-footerline *") ]
          .filter((el) => outside(el.getBoundingClientRect(), screen))
        return [ ...inPanel, ...inChrome ].map(describe)
      })()
    JS
  end

  # Text too wide for its own box: a grid track can't overflow, so the reading
  # lands on its neighbour and nothing leaves the screen at all.
  def clipped_text(key)
    evaluate_script(<<~JS)
      (() => {
        const selector = ".wii-header__title, .wii-header__location, .wii-arrow, .wii-chrome-link, " +
          "#panel_#{key} :is(.wii-temp, .wii-condition, .wii-index__value, .wii-index__label, .wii-index__heading, " +
          ".wii-stat__value, .wii-day__high, .wii-day__condition, .wii-sixhour__range, .wii-sixhour__condition)"
        return [ ...document.querySelectorAll(selector) ]
          .filter((el) => el.getBoundingClientRect().width > 0 && el.scrollWidth > el.clientWidth + 1)
          .map((el) => `${el.className}: ${el.scrollWidth}px of text in ${el.clientWidth}px ("${el.textContent.trim().slice(0, 20)}")`)
      })()
    JS
  end

  # A centred column with too little height overflows both ways, over whatever
  # is above and below it and still inside the panel.
  def overlapping_blocks(key)
    evaluate_script(<<~JS)
      (() => {
        const blocks = [ ...document.querySelectorAll("#panel_#{key} :is(.weather-icon, .wii-temp, .wii-condition, .wii-stats, .wii-sixhour-hint)") ]
          .filter((el) => !el.closest(".wii-sixhour, .wii-fiveday"))
          .map((el) => [ el.getAttribute("class"), el.getBoundingClientRect() ])
          .filter(([ , box ]) => box.width > 0)
        return blocks.flatMap(([ a, p ], i) => blocks.slice(i + 1)
          .filter(([ , q ]) => p.left < q.right - 1 && q.left < p.right - 1 && p.top < q.bottom - 1 && q.top < p.bottom - 1)
          .map(([ b ]) => `${a} / ${b}`))
      })()
    JS
  end

  # Chrome sizes the *window*, so add on whatever its toolbars take. It also
  # resizes in its own time, and measuring before it's done would quietly test a
  # different screen from the one asked for — so wait for the size to arrive.
  def resize_viewport_to(width, height)
    toolbars = evaluate_script("[ outerWidth - innerWidth, outerHeight - innerHeight ]")
    page.driver.browser.manage.window.resize_to(width + toolbars[0], height + toolbars[1])

    Selenium::WebDriver::Wait.new(timeout: 5, message: "viewport never became #{width}x#{height}").until do
      evaluate_script("[ innerWidth, innerHeight ]") == [ width, height ]
    end
  end
end
