"""Tests for difficulty module."""

import time
from difficulty import DifficultyProfile, DifficultyLevel


def test_easy_profile_short_delays():
    profile = DifficultyProfile("easy")
    min_d, max_d = profile.get_delay_range()
    assert min_d == 1.0
    assert max_d == 5.0


def test_hard_profile_long_delays():
    profile = DifficultyProfile("hard")
    min_d, max_d = profile.get_delay_range()
    assert min_d == 30.0
    assert max_d == 120.0


def test_easy_is_verbose():
    profile = DifficultyProfile(DifficultyLevel.EASY)
    assert profile.is_verbose() is True


def test_hard_should_cleanup():
    profile = DifficultyProfile("hard")
    assert profile.should_cleanup() is True


def test_medium_no_cleanup():
    profile = DifficultyProfile("medium")
    assert profile.should_cleanup() is False


def test_tool_flags_easy():
    profile = DifficultyProfile("easy")
    flags = profile.get_tool_flags("impacket")
    assert "-debug" in flags


def test_tool_flags_medium():
    profile = DifficultyProfile("medium")
    flags = profile.get_tool_flags("impacket")
    assert flags == []


def test_delay_within_range():
    profile = DifficultyProfile("easy")
    start = time.time()
    actual = profile.delay()
    elapsed = time.time() - start
    assert 1.0 <= actual <= 5.0
    assert 1.0 <= elapsed <= 6.0  # Allow some tolerance


if __name__ == "__main__":
    test_easy_profile_short_delays()
    test_hard_profile_long_delays()
    test_easy_is_verbose()
    test_hard_should_cleanup()
    test_medium_no_cleanup()
    test_tool_flags_easy()
    test_tool_flags_medium()
    print("All tests passed!")
