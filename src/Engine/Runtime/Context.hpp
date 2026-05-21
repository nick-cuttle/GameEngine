/**
 * @file  Context.hpp
 * @brief Defines the Context class, which serves as a central point for managing engine-wide
 *        resources and configurations.
 *
 *
 */

#pragma once

#include <Engine/Core/Logger.hpp>
#include <Engine/Core/Paths.hpp>
#include <Engine/Windowing/WindowSystem.hpp>

namespace Engine
{
/// @brief Manages configurations and context for the engine
class Context
{
public:
    /// @brief Releases context-owned engine services if still active.
    ~Context();

    /// @brief Initializes the engine context, including paths.
    void initialize();

    /// @brief Shuts down context-owned engine services in dependency order.
    /// @details Safe to call more than once. Window resources are released before logging backend
    ///          teardown so subsystem loggers remain valid during shutdown.
    void shutdown();

    /// @brief Engine-wide filesystem paths initialized during context startup.
    Paths paths;
    /// @brief Engine-wide logging backend initialized during context startup.
    LoggingSystem loggingSystem;
    /// @brief Engine-wide windowing service initialized during context startup.
    WindowSystem windowSystem;
};
} // namespace Engine
