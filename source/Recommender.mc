import Toybox.Lang;

class Recommendation {
	var workoutId as Number;
	var programComplete as Boolean;

	function initialize(workoutId as Number, programComplete as Boolean) {
		self.workoutId = workoutId;
		self.programComplete = programComplete;
	}
}

// Pure recommendation rules. Callers pass today so the rules do not read the clock.
module Recommender {
	// Two weeks, counted in calendar days since the newest entry's date.
	const RESTART_DAYS_SINCE = 14;

	function recommend(latest as HistoryEntry?, today as CalendarDay, maxWorkoutId as Number) as Recommendation {
		if (latest == null) {
			return new Recommendation(FIRST_WORKOUT_ID, false);
		}
		var latestEntry = latest as HistoryEntry;
		// No workout in the last two weeks: start again at workout 1. The program
		// is not marked complete, whatever the last rating was.
		if (latestEntry.date.daysUntil(today) >= RESTART_DAYS_SINCE) {
			return new Recommendation(FIRST_WORKOUT_ID, false);
		}
		var raw = latestEntry.workoutId + Rating.step(latestEntry.rating);
		var complete = raw > maxWorkoutId;
		var clamped = raw;
		if (clamped < FIRST_WORKOUT_ID) {
			clamped = FIRST_WORKOUT_ID;
		}
		if (clamped > maxWorkoutId) {
			clamped = maxWorkoutId;
		}
		return new Recommendation(clamped, complete);
	}
}
