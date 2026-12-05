#import "M26Logger.h"
#include <stdio.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <time.h>

static NSString *const kM26LogDirPath = @"/var/mobile/Library/Logs";
static NSString *const kM26LogFilePath = @"/var/mobile/Library/Logs/HomeGlass9.log";
static NSString *const kM26LogBackupPath = @"/var/mobile/Library/Logs/HomeGlass9.log.1";
static const off_t kM26MaxLogSizeBytes = 512 * 1024; // 512 KB

static dispatch_queue_t M26LoggerQueue(void) {
    static dispatch_queue_t queue = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        queue = dispatch_queue_create("com.homeglass9.logger", DISPATCH_QUEUE_SERIAL);
    });
    return queue;
}

static const char *M26LevelTag(M26LogLevel level) {
    switch (level) {
        case M26LogLevelWarn:  return "WARN";
        case M26LogLevelError: return "ERROR";
        case M26LogLevelPerf:  return "PERF";
        case M26LogLevelInfo:
        default:               return "INFO";
    }
}

static void M26AppendLineToDisk(const char *levelTag, NSString *message) {
    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm fileExistsAtPath:kM26LogDirPath]) {
        [fm createDirectoryAtPath:kM26LogDirPath
      withIntermediateDirectories:YES
                       attributes:nil
                            error:nil];
    }

    const char *logPath = [kM26LogFilePath fileSystemRepresentation];
    const char *backupPath = [kM26LogBackupPath fileSystemRepresentation];

    struct stat st;
    if (stat(logPath, &st) == 0 && st.st_size >= kM26MaxLogSizeBytes) {
        unlink(backupPath);
        rename(logPath, backupPath);
    }

    struct timeval tv;
    gettimeofday(&tv, NULL);
    struct tm tmNow;
    localtime_r(&tv.tv_sec, &tmNow);

    char timestamp[32];
    strftime(timestamp, sizeof(timestamp), "%Y-%m-%d %H:%M:%S", &tmNow);
    int millis = (int)(tv.tv_usec / 1000);

    FILE *fp = fopen(logPath, "a");
    if (!fp) {
        return;
    }

    const char *utf8Msg = [message UTF8String];
    fprintf(fp, "[%s.%03d] [%s] %s\n", timestamp, millis, levelTag, utf8Msg ? utf8Msg : "(null)");
    fclose(fp);
}

void M26LogWrite(M26LogLevel level, BOOL synchronous, NSString *format, ...) {
    if (!format) {
        return;
    }

    va_list args;
    va_start(args, format);
    NSString *message = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);

    const char *tag = M26LevelTag(level);
    dispatch_queue_t q = M26LoggerQueue();

    if (synchronous) {
        dispatch_sync(q, ^{
            M26AppendLineToDisk(tag, message);
        });
    } else {
        dispatch_async(q, ^{
            M26AppendLineToDisk(tag, message);
        });
    }
}

CFAbsoluteTime M26TimerStart(void) {
    return CFAbsoluteTimeGetCurrent();
}

void M26LogPerf(NSString *label, CFAbsoluteTime startTime) {
    double elapsedMs = (CFAbsoluteTimeGetCurrent() - startTime) * 1000.0;
    M26LogWrite(M26LogLevelPerf, NO, @"%@ took %.2f ms", label ?: @"task", elapsedMs);
}
