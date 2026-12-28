// Exact training days (FR-055): puts a week's sessions on the weekdays the user chose, so that no
// two consecutive days train the same primary muscle (FR-002a). Pure.
import type { DraftExercise, Library } from './plan-draft.ts';

interface DaySession {
  day_of_week: number;
  exercises: DraftExercise[];
}

/** `count` of the chosen days, as evenly spread as possible (free plans use at most 4). */
export function pickDays(chosen: number[], count: number): number[] {
  const days = [...new Set(chosen)].filter((d) => d >= 1 && d <= 7).sort((a, b) => a - b);
  if (days.length <= count) return days;
  let best: number[] = [];
  let bestGap = -1;
  for (const set of combinations(days, count)) {
    const gap = smallestGap(set);
    if (gap > bestGap) [best, bestGap] = [set, gap];
  }
  return best;
}

/** Sessions on exactly `days`, keeping their order when possible; null when no order is safe. */
export function arrangeOn<T extends DaySession>(sessions: T[], days: number[], library: Library): T[] | null {
  if (sessions.length !== days.length) return null;
  const muscles = sessions.map((s) =>
    new Set(s.exercises.flatMap((e) => library.get(e.exercise_slug)?.muscle_primary ?? []))
  );
  const order: number[] = [];
  const place = (at: number): boolean => {
    if (at === days.length) return true;
    for (let i = 0; i < sessions.length; i++) {
      if (order.includes(i)) continue;
      const clash = at > 0 && days[at] - days[at - 1] === 1 && [...muscles[order[at - 1]]].some((m) => muscles[i].has(m));
      if (clash) continue;
      order.push(i);
      if (place(at + 1)) return true;
      order.pop();
    }
    return false;
  };
  return place(0) ? order.map((i, at) => ({ ...sessions[i], day_of_week: days[at] })) : null;
}

/** The safe arrangement whose days are closest to the chosen ones. */
export function arrangeNear<T extends DaySession>(sessions: T[], days: number[], library: Library): T[] | null {
  const distance = (set: number[]) => set.reduce((n, d, i) => n + Math.abs(d - days[i]), 0);
  const options = combinations([1, 2, 3, 4, 5, 6, 7], days.length).sort((a, b) => distance(a) - distance(b));
  for (const set of options) {
    const placed = arrangeOn(sessions, set, library);
    if (placed) return placed;
  }
  return null;
}

function combinations(items: number[], count: number): number[][] {
  if (count === 0) return [[]];
  return items.flatMap((x, i) => combinations(items.slice(i + 1), count - 1).map((rest) => [x, ...rest]));
}

/** Smallest number of days between two sessions, counting Sunday → Monday. */
function smallestGap(days: number[]): number {
  if (days.length < 2) return 7;
  return Math.min(...days.map((d, i) => i + 1 < days.length ? days[i + 1] - d : days[0] + 7 - d));
}
