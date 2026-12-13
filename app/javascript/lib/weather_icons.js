// Inline SVG weather glyphs keyed by condition group. These are rasterized and
// registered as map images (see globe_controller.js); the symbol layer picks
// one per feature via its `icon` property. The WMO code -> group mapping lives
// server-side in app/models/concerns/weather_code.rb (WeatherCode.icon_group).

const CLOUD = '<path d="M7 15h10a4 4 0 0 0 0-8 6 6 0 0 0-11.3 1.8A3.6 3.6 0 0 0 7 15z" fill="#e8eef7"/>'

// A cloud raised slightly so precipitation shows beneath it. The storm variant
// is darker, for the heavier conditions (heavy rain, hail).
const PRECIP_CLOUD = '<path d="M7 13h10a4 4 0 0 0 0-8 6 6 0 0 0-11.3 1.8A3.6 3.6 0 0 0 7 13z" fill="#e8eef7"/>'
const STORM_CLOUD = '<path d="M7 13h10a4 4 0 0 0 0-8 6 6 0 0 0-11.3 1.8A3.6 3.6 0 0 0 7 13z" fill="#cdd8ea"/>'

// The cloud moved down and right, for a sun or moon peeking out above it. With
// the plain CLOUD the sun sat almost entirely behind it, and at marker size
// partly cloudy was indistinguishable from overcast.
const PEEK_CLOUD = '<path d="M9 19h10a4 4 0 0 0 0-8 6 6 0 0 0-11.3 1.8A3.6 3.6 0 0 0 9 19z" fill="#e8eef7"/>'

// The sun behind PEEK_CLOUD: five rays sweeping from 7:30 round to 1:30, the
// side the cloud leaves open. Unlike WeatherIconsHelper#sun there's no 3
// o'clock ray: this cloud's shoulder rises past it, and all that showed was a
// stub that read as a broken ray.
const PEEK_SUN =
  '<circle cx="8.5" cy="8.5" r="3.8" fill="#ffd257"/>' +
  '<g stroke="#ffd257" stroke-width="1.6" stroke-linecap="round">' +
  '<line x1="4.8" y1="12.2" x2="3.7" y2="13.3"/><line x1="3.3" y1="8.5" x2="1.7" y2="8.5"/>' +
  '<line x1="4.8" y1="4.8" x2="3.7" y2="3.7"/><line x1="8.5" y1="3.3" x2="8.5" y2="1.7"/>' +
  '<line x1="12.2" y1="4.8" x2="13.3" y2="3.7"/></g>'

// A lightning bolt for the thunder/hail glyphs.
const BOLT = '<path d="M12.5 13l-3.5 5h2.4L10.2 22l4-5.2h-2.5l0.8-3.8z" fill="#ffd257"/>'

// Crescent moon, in a paler gold than the sun; scaled/positioned inline where
// it peeks from behind a cloud (partly_night).
const MOON = '<path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z" fill="#ffe08a"/>'

// The glyphs are drawn in 0–24, but the viewBox reaches HALO_PAD past it on
// every side so the halo has somewhere to go instead of being clipped at the
// edge. globe_controller's ICON_SIZE grows to match, so the glyphs themselves
// stay the same size on screen.
export const HALO_PAD = 1.5
const VIEW = `${-HALO_PAD} ${-HALO_PAD} ${24 + 2 * HALO_PAD} ${24 + 2 * HALO_PAD}`

// A dark outline, the same #030a1b as the city labels' text halo, so pale
// clouds and snow still read over ice, desert and the satellite imagery's own
// cloud. It has to be drawn into the image: Mapbox's icon-halo-* only applies
// to single-colour SDF icons. Grown with a dilate before it's softened, so it
// reads as an edge rather than a smudge.
const HALO =
  `<filter id="halo" filterUnits="userSpaceOnUse" x="${-HALO_PAD}" y="${-HALO_PAD}" width="${24 + 2 * HALO_PAD}" height="${24 + 2 * HALO_PAD}">` +
  '<feMorphology in="SourceAlpha" operator="dilate" radius="0.5" result="grown"/>' +
  '<feGaussianBlur in="grown" stdDeviation="0.45" result="soft"/>' +
  '<feFlood flood-color="#030a1b" flood-opacity="0.75"/>' +
  '<feComposite in2="soft" operator="in"/>' +
  '<feMerge><feMergeNode/><feMergeNode in="SourceGraphic"/></feMerge>' +
  "</filter>"

const svg = (body) =>
  `<svg viewBox="${VIEW}" xmlns="http://www.w3.org/2000/svg"><defs>${HALO}</defs>` +
  `<g filter="url(#halo)">${body}</g></svg>`

export const WEATHER_ICONS = {
  // The four straight rays stop a unit short of the edge: their round caps
  // reach half a stroke past the end, and ending on 1/23 put them on 0/24.
  clear:
    svg('<circle cx="12" cy="12" r="5" fill="#ffd257"/><g stroke="#ffd257" stroke-width="2" stroke-linecap="round"><line x1="12" y1="2" x2="12" y2="4"/><line x1="12" y1="20" x2="12" y2="22"/><line x1="2" y1="12" x2="4" y2="12"/><line x1="20" y1="12" x2="22" y2="12"/><line x1="4.4" y1="4.4" x2="5.8" y2="5.8"/><line x1="18.2" y1="18.2" x2="19.6" y2="19.6"/><line x1="4.4" y1="19.6" x2="5.8" y2="18.2"/><line x1="18.2" y1="5.8" x2="19.6" y2="4.4"/></g>'),
  clear_night:
    svg(MOON),
  partly:
    svg(PEEK_SUN + PEEK_CLOUD),
  partly_night:
    svg('<g transform="translate(1 1) scale(0.5)">' + MOON + "</g>" + PEEK_CLOUD),
  overcast:
    svg(CLOUD),
  fog:
    svg(PRECIP_CLOUD + '<g stroke="#cfd8e6" stroke-width="2" stroke-linecap="round"><line x1="5" y1="17" x2="19" y2="17"/><line x1="7" y1="20.5" x2="17" y2="20.5"/></g>'),
  drizzle:
    svg(PRECIP_CLOUD + '<g stroke="#9cc3ff" stroke-width="2" stroke-linecap="round"><line x1="9" y1="16" x2="9" y2="18"/><line x1="13" y1="16" x2="13" y2="18"/><line x1="17" y1="16" x2="17" y2="18"/><line x1="11" y1="19.5" x2="11" y2="21"/><line x1="15" y1="19.5" x2="15" y2="21"/></g>'),
  rain:
    svg(PRECIP_CLOUD + '<g stroke="#7fb2ff" stroke-width="2" stroke-linecap="round"><line x1="8" y1="16" x2="7" y2="20.5"/><line x1="12" y1="16" x2="11" y2="20.5"/><line x1="16" y1="16" x2="15" y2="20.5"/></g>'),
  heavy_rain:
    svg(STORM_CLOUD + '<g stroke="#4aa3ff" stroke-width="2.4" stroke-linecap="round"><line x1="7" y1="15.5" x2="5.5" y2="21"/><line x1="11" y1="15.5" x2="9.5" y2="21"/><line x1="15" y1="15.5" x2="13.5" y2="21"/><line x1="18.5" y1="15.5" x2="17" y2="20"/></g>'),
  sleet:
    svg(PRECIP_CLOUD + '<g stroke="#7fb2ff" stroke-width="2" stroke-linecap="round"><line x1="9" y1="16" x2="8" y2="19"/><line x1="16" y1="16" x2="15" y2="19"/></g><circle cx="12.5" cy="19" r="1.5" fill="#d6e6ff"/>'),
  snow:
    svg(PRECIP_CLOUD + '<g fill="#d6e6ff"><circle cx="8" cy="18" r="1.4"/><circle cx="12" cy="20" r="1.4"/><circle cx="16" cy="18" r="1.4"/></g>'),
  heavy_snow:
    svg(PRECIP_CLOUD + '<g fill="#d6e6ff"><circle cx="8" cy="17.5" r="1.4"/><circle cx="12" cy="16.5" r="1.4"/><circle cx="16" cy="17.5" r="1.4"/><circle cx="10" cy="20.5" r="1.4"/><circle cx="14" cy="20.5" r="1.4"/></g>'),
  thunder:
    svg(PRECIP_CLOUD + BOLT),
  hail:
    svg(STORM_CLOUD + BOLT + '<g fill="#eaf2ff"><circle cx="8" cy="19" r="1.5"/><circle cx="17" cy="18.5" r="1.5"/></g>'),
  unknown:
    svg('<circle cx="12" cy="12" r="4.5" fill="#94a3b8"/>')
}
