/**
 * @file  Context.cpp
 * @brief Implements the Context class, which serves as a central point for managing engine-wide
 *
 *
 */

#include "Context.hpp"

namespace Engine
{

Context::~Context()
{
    shutdown();
}

void Context::initialize()
{
    paths.initialize();

    LoggingConfiguration loggingConfiguration;
    loggingConfiguration.logDirectory = paths.logs();
    loggingSystem.initialize(loggingConfiguration);

    auto windowLogger{loggingSystem.createSubsystemLogger("WindowSystem")};
    windowSystem.initialize(windowLogger);
}

void Context::shutdown()
{
    windowSystem.shutdown();
    loggingSystem.shutdown();
}

} // namespace Engine
