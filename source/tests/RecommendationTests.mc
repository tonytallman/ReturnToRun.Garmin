import Toybox.Lang;
import Toybox.Test;

(:test)
function testRecommendationRatings(logger as Test.Logger) as Boolean {
	logger.debug("recommendation ratings");
	var today = TestSupport.sampleMonday();
	TestSupport.expectEqual(0, Rating.BAD, "bad");
	TestSupport.expectEqual(1, Rating.OK, "ok");
	TestSupport.expectEqual(2, Rating.GOOD, "good");
	TestSupport.expectEqual(3, Rating.GREAT, "great");
	TestSupport.expectEqual(-1, Rating.step(Rating.BAD), "bad step");
	TestSupport.expectEqual(0, Rating.step(Rating.OK), "ok step");
	TestSupport.expectEqual(1, Rating.step(Rating.GOOD), "good step");
	TestSupport.expectEqual(2, Rating.step(Rating.GREAT), "great step");
	TestSupport.expectFalse(Rating.isValid(4), "rating 4");
	TestSupport.expectFalse(Rating.isValid(-1), "rating -1");

	TestSupport.expectRecommendation(null, today, 1, false, "empty history");
	TestSupport.expectRecommendation(new HistoryEntry(today, 10, Rating.BAD), today, 9, false, "bad");
	TestSupport.expectRecommendation(new HistoryEntry(today, 10, Rating.OK), today, 10, false, "ok");
	TestSupport.expectRecommendation(new HistoryEntry(today, 10, Rating.GOOD), today, 11, false, "good");
	TestSupport.expectRecommendation(new HistoryEntry(today, 10, Rating.GREAT), today, 12, false, "great");
	TestSupport.expectRecommendation(new HistoryEntry(today.plusDays(1), 10, Rating.OK), today, 10, false, "an entry dated after today still uses only its rating");
	return true;
}

(:test)
function testRecommendationShortGaps(logger as Test.Logger) as Boolean {
	logger.debug("recommendation keeps the rating result for gaps under two weeks");
	var monday = TestSupport.sampleMonday();
	TestSupport.expectRecommendation(new HistoryEntry(monday, 10, Rating.GOOD), monday, 11, false, "same day");
	TestSupport.expectRecommendation(new HistoryEntry(monday, 10, Rating.GOOD), monday.plusDays(1), 11, false, "1 day later");
	TestSupport.expectRecommendation(new HistoryEntry(monday, 10, Rating.GOOD), monday.plusDays(13), 11, false, "13 days later");
	TestSupport.expectRecommendation(new HistoryEntry(monday, 10, Rating.OK), monday.plusDays(7), 10, false, "a week later still repeats");
	TestSupport.expectRecommendation(new HistoryEntry(monday, 40, Rating.GREAT), monday.plusDays(13), 40, true, "a Great on 40 still completes after 13 days");
	TestSupport.expectRecommendation(new HistoryEntry(monday, 2, Rating.BAD), monday.plusDays(6), 1, false, "Bad still steps back after a gap, and stays at 1");
	return true;
}

(:test)
function testRecommendationTwoWeekRestart(logger as Test.Logger) as Boolean {
	logger.debug("recommendation restarts at workout 1 after two weeks without a workout");
	var monday = TestSupport.sampleMonday();
	TestSupport.expectEqual(14, Recommender.RESTART_DAYS_SINCE, "two weeks");
	TestSupport.expectRecommendation(new HistoryEntry(monday, 10, Rating.GOOD), monday.plusDays(14), 1, false, "14 days later restarts");
	TestSupport.expectRecommendation(new HistoryEntry(monday, 10, Rating.OK), monday.plusDays(15), 1, false, "15 days later restarts");
	TestSupport.expectRecommendation(new HistoryEntry(monday, 10, Rating.OK), monday.plusDays(30), 1, false, "30 days later restarts");
	TestSupport.expectRecommendation(new HistoryEntry(monday, 40, Rating.GREAT), monday.plusDays(14), 1, false, "a restart does not mark the program complete");
	TestSupport.expectRecommendation(new HistoryEntry(new CalendarDay(2026, 12, 25), 10, Rating.GOOD), new CalendarDay(2027, 1, 8), 1, false, "14 days across a year");
	TestSupport.expectRecommendation(new HistoryEntry(new CalendarDay(2026, 12, 25), 10, Rating.GOOD), new CalendarDay(2027, 1, 7), 11, false, "13 days across a year");

	var progress = TestSupport.openStore(100).progress;
	TestSupport.expectEqual(1, progress.recommend(monday).workoutId, "empty history recommends 1");
	progress.addEntry(monday, 40, Rating.GOOD);
	TestSupport.expectTrue(progress.shouldShowProgramComplete(monday.plusDays(13)), "completion still shows 13 days later");
	TestSupport.expectFalse(progress.shouldShowProgramComplete(monday.plusDays(14)), "completion does not show after two weeks");
	TestSupport.expectEqual(1, progress.recommend(monday.plusDays(14)).workoutId, "history is kept; only the recommendation restarts");
	return true;
}

(:test)
function testRecommendationClamping(logger as Test.Logger) as Boolean {
	logger.debug("recommendation clamping");
	var today = TestSupport.sampleMonday();
	TestSupport.expectRecommendation(new HistoryEntry(today, 1, Rating.BAD), today, 1, false, "bad on 1");
	TestSupport.expectRecommendation(new HistoryEntry(today, 2, Rating.BAD), today, 1, false, "bad on 2");
	TestSupport.expectRecommendation(new HistoryEntry(today, 40, Rating.BAD), today, 39, false, "bad on 40");
	TestSupport.expectRecommendation(new HistoryEntry(today, 40, Rating.OK), today, 40, false, "ok on 40");
	TestSupport.expectRecommendation(new HistoryEntry(today, 40, Rating.GOOD), today, 40, true, "good on 40");
	TestSupport.expectRecommendation(new HistoryEntry(today, 40, Rating.GREAT), today, 40, true, "great on 40");
	TestSupport.expectRecommendation(new HistoryEntry(today, 39, Rating.GOOD), today, 40, false, "good on 39");
	TestSupport.expectRecommendation(new HistoryEntry(today, 39, Rating.GREAT), today, 40, true, "great on 39");
	TestSupport.expectRecommendation(new HistoryEntry(today, 38, Rating.GREAT), today, 40, false, "great on 38");

	return true;
}


(:test)
function testRecommendationUsesLatestEntry(logger as Test.Logger) as Boolean {
	logger.debug("recommendation uses the latest entry");
	var monday = TestSupport.sampleMonday();
	var progress = TestSupport.openStore(100).progress;
	progress.addEntry(monday, 10, Rating.OK);
	progress.addEntry(monday, 12, Rating.BAD);
	TestSupport.expectEqual(12, (progress.latest() as HistoryEntry).workoutId, "same-day add is newest");
	TestSupport.expectRecommendation(progress.latest(), monday, 11, false, "latest same-day rating");

	progress.addEntry(monday.plusDays(-3), 30, Rating.GREAT);
	TestSupport.expectEqual(12, (progress.latest() as HistoryEntry).workoutId, "older date stays behind");
	TestSupport.expectRecommendation(progress.latest(), monday, 11, false, "older entry is not the recommendation");
	return true;
}
