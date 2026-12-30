// Relative dates such as "3 days ago", using the browser's Intl.RelativeTimeFormat.
// The thresholds for moving to the next unit are the ones moment's fromNow() used.

// The pages are in English, so don't follow the browser's locale
const formatter = new Intl.RelativeTimeFormat("en", { numeric: "always" });

const DAYS_PER_MONTH = 146097 / 4800; // average over the 400 year calendar cycle

// A date without a time is local midnight. new Date() would read it as UTC
// midnight, which is the previous day west of Greenwich.
function parseDate(value) {
  const match = /^(\d{4})-(\d{2})-(\d{2})(T.+)?$/.exec(value || "");
  if (!match) return null;

  const [, year, month, day, time] = match;
  if (time) {
    const date = new Date(value);
    return Number.isNaN(date.getTime()) ? null : date;
  }

  const date = new Date(Number(year), Number(month) - 1, Number(day));
  // new Date() rolls 30 February over into March
  return date.getMonth() === Number(month) - 1 && date.getDate() === Number(day) ? date : null;
}

// Returns null when the value is not a date
export function relativeTime(value, now = new Date()) {
  const date = parseDate(value);
  if (!date) return null;

  const difference = date - now;
  const direction = difference > 0 ? 1 : -1;
  const seconds = Math.abs(difference) / 1000;
  const minutes = seconds / 60;
  const hours = minutes / 60;
  const days = hours / 24;
  const months = days / DAYS_PER_MONTH;
  const format = (amount, unit) => formatter.format(direction * Math.round(amount), unit);

  if (Math.round(seconds) < 45) return direction > 0 ? "in a few seconds" : "a few seconds ago";
  if (Math.round(minutes) < 45) return format(minutes, "minute");
  if (Math.round(hours) < 22) return format(hours, "hour");
  if (Math.round(days) < 26) return format(days, "day");
  if (Math.round(months) < 11) return format(months, "month");
  return format(months / 12, "year");
}

// Replaces each element's text, keeping it when the datetime can't be read
export function showRelativeTimes(elements, now = new Date()) {
  elements.forEach(function(element) {
    const text = relativeTime(element.getAttribute("datetime"), now);
    if (text) element.textContent = text;
  });
}
