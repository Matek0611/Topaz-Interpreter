#ifndef TOPAZ_H
#define TOPAZ_H

#include <stdbool.h>
#include <stdint.h>
#include <wchar.h>

#ifdef _WIN32
#define TPZCALL __stdcall
typedef wchar_t tpzchar;
#else
#define TPZCALL
typedef uint16_t tpzchar;
#endif

#ifdef __cplusplus
extern "C" {
#endif

typedef void *TopazHandle;

typedef enum {
    TOPAZ_EVENT_INPUT = 0,
    TOPAZ_EVENT_OUTPUT = 1,
    TOPAZ_EVENT_ERROR = 2,
    TOPAZ_EVENT_HINT = 3
} TopazEventKind;

typedef tpzchar (TPZCALL *TopazInputCallback)(void *userData);
typedef void (TPZCALL *TopazOutputCallback)(void *userData, const tpzchar *text, int length);
typedef void (TPZCALL *TopazHintCallback)(void *userData, const tpzchar *fileName,
                                          const tpzchar *message, int line, int column);

uint64_t TPZCALL TopazFullVersion(void);
bool TPZCALL TopazIsKeyboardInterrupted(void);

bool TPZCALL TopazIsValidInterpreterHandle(TopazHandle handle);
bool TPZCALL TopazCreateInterpreter(TopazHandle *handle);
bool TPZCALL TopazFreeInterpreter(TopazHandle *handle);

void TPZCALL TopazSetInterpreterEvent(TopazHandle handle, int kind, void *callback, void *userData);
bool TPZCALL TopazSetPackagesPath(TopazHandle handle, const tpzchar *path);

bool TPZCALL TopazRunCode(TopazHandle handle, const tpzchar *name, const tpzchar *code);
bool TPZCALL TopazRunFile(TopazHandle handle, const tpzchar *fileName);
bool TPZCALL TopazStopExecution(TopazHandle handle);

int64_t TPZCALL TopazGetExitCode(TopazHandle handle);
int TPZCALL TopazGetLastError(TopazHandle handle, tpzchar *buffer, int capacity);

#ifdef __cplusplus
}
#endif

#endif
