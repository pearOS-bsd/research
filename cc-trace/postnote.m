/* postnote NAME: posts a distributed notification (what System Settings posts after it writes a preference).  clang -fobjc-arc -o postnote postnote.m -framework Foundation */
#import <Foundation/Foundation.h>
int main(int argc, char **argv) { @autoreleasepool { [[NSDistributedNotificationCenter defaultCenter] postNotificationName: @(argv[1]) object: nil userInfo: nil deliverImmediately: YES]; usleep(200000); } return 0; }
