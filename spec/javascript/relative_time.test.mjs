import { test } from "node:test";
import assert from "node:assert/strict";
import { relativeTime, showRelativeTimes } from "../../app/javascript/relative_time.mjs";

// West of Greenwich, where reading a plain date as UTC gives the wrong day
process.env.TZ = "America/Chicago";

const now = new Date("2026-06-15T12:00:00Z");
const SECOND = 1;
const MINUTE = 60 * SECOND;
const HOUR = 60 * MINUTE;
const DAY = 24 * HOUR;

const at = (secondsFromNow) => new Date(now.getTime() + secondsFromNow * 1000).toISOString();

// [seconds away, wording without "ago" or "in"]
const cases = [
  [0, "a few seconds"],
  [44 * SECOND, "a few seconds"],
  [45 * SECOND, "1 minute"],
  [89 * SECOND, "1 minute"],
  [90 * SECOND, "2 minutes"],
  [44 * MINUTE, "44 minutes"],
  [45 * MINUTE, "1 hour"],
  [90 * MINUTE, "2 hours"],
  [21 * HOUR, "21 hours"],
  [22 * HOUR, "1 day"],
  [3 * DAY, "3 days"],
  [25 * DAY, "25 days"],
  [26 * DAY, "1 month"],
  [46 * DAY, "2 months"],
  [319 * DAY, "10 months"],
  [320 * DAY, "1 year"],
  [547 * DAY, "1 year"],
  [549 * DAY, "2 years"],
  [10 * 365 * DAY, "10 years"],
];

test("past dates", () => {
  for (const [seconds, words] of cases) {
    assert.equal(relativeTime(at(-seconds), now), `${words} ago`, `${seconds} seconds ago`);
  }
});

test("future dates", () => {
  // now itself counts as the past
  for (const [seconds, words] of cases.filter(([seconds]) => seconds > 0)) {
    assert.equal(relativeTime(at(seconds), now), `in ${words}`, `in ${seconds} seconds`);
  }
});

test("a time with an offset, as Rails writes it", () => {
  assert.equal(relativeTime("2026-06-15T04:00:00-05:00", now), "3 hours ago");
});

test("a plain date is local midnight", () => {
  const morning = new Date("2026-06-15T11:00:00-05:00");
  // Read as UTC midnight this would be 4 days ago
  assert.equal(relativeTime("2026-06-12", morning), "3 days ago");
  assert.equal(relativeTime("2026-06-15", morning), "11 hours ago");
});

test("a missing or invalid date", () => {
  for (const value of [null, undefined, "", "soon", "2026-13-01", "2026-02-30", "2026-06-15Tnoon"]) {
    assert.equal(relativeTime(value, now), null, String(value));
  }
});

test("elements get the relative date, or keep their text", () => {
  const element = (datetime) => ({ textContent: "original", getAttribute: () => datetime });
  const elements = [element(at(-3 * DAY)), element(null), element("soon")];

  showRelativeTimes(elements, now);

  assert.deepEqual(elements.map((e) => e.textContent), ["3 days ago", "original", "original"]);
});
