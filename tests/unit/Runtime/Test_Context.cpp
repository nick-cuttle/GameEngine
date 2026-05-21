/**
 * @file  Test_Context.cpp
 * @brief Tests the Context class, which manages engine-wide paths and logging.
 */

#include <Engine/Runtime/Context.hpp>
#include <SpdlogTestGuard.hpp>

#include <SDL3/SDL.h>
#include <catch2/catch_test_macros.hpp>

#include <filesystem>

TEST_CASE("Context", "[unit][runtime][context]")
{
    Engine::Tests::SpdlogTestGuard spdlog;
    REQUIRE(SDL_SetHintWithPriority(SDL_HINT_VIDEO_DRIVER, "dummy", SDL_HINT_OVERRIDE));

    Engine::Context context;
    context.initialize();
    context.loggingSystem.flush();

    SECTION("initialize")
    {
        // check that paths are initialized with expected defaults and log directory is created.
        REQUIRE(!context.paths.base().empty());
        REQUIRE(context.paths.logs() == context.paths.base() / "logs");
        REQUIRE(context.paths.assets() == context.paths.base() / "assets");

        REQUIRE(std::filesystem::is_directory(context.paths.logs()));

        // confirm logger is initialized with expected defaults and log file is created.
        REQUIRE(std::filesystem::exists(context.paths.logs() / "Engine.log"));
    }

    SECTION("owns initialized window system")
    {
        Engine::WindowEventPollResult pollResult = context.windowSystem.pollWindowEvents();

        REQUIRE(pollResult.windowEvents.empty());
        REQUIRE_FALSE(pollResult.isApplicationQuitRequested);
    }

    context.shutdown();
    context.shutdown();
}
