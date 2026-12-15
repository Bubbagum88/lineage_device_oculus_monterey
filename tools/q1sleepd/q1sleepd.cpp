// SPDX-License-Identifier: MIT
/*
 * q1sleepd: sleeps the Quest 1 when it is taken off (see docs/SLEEP.md).
 *
 * Reads the prox/mount events of the sensors HAL (HIDL, hand-written hwbinder client: the HAL's
 * .hal file is not in this tree, the codes come from its generated Java interface):
 *   vendor.oculus.hardware.sensors_java@1.0::IPowerstate        1 registerPowerstateCallback(cb)
 *                                                                2 unregisterPowerstateCallback(cb)
 *                                                                3 isMounted() -> bool
 *   vendor.oculus.hardware.sensors_java@1.0::IPowerstateCallback 1 (oneway) notifyPowerstateEvent(int32)
 *   event: 0 system up, 1 system down, 2 prox on (put on), 3 prox off (taken off)
 *
 * Usage: q1sleepd [-l] [-v]    -l log only (default): print events and what it would do, act on nothing.
 *        q1sleepd -a           act: screen sleep/wake and tell ovrstub.
 * Settings (properties): persist.q1.autosleep_s (default 15, -1 never), persist.q1.autowake (default 1).
 */
#include <dirent.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

#include <android/log.h>
#include <cutils/properties.h>
#include <hidl/HidlTransportSupport.h>
#include <hidl/ServiceManagement.h>
#include <hwbinder/Binder.h>
#include <hwbinder/IBinder.h>
#include <hwbinder/Parcel.h>
#include <android/hidl/manager/1.0/IServiceManager.h>

extern "C" {
#include "q1sleep_sm.h"
}

using android::sp;
using android::status_t;
using android::hardware::BHwBinder;
using android::hardware::IBinder;
using android::hardware::Parcel;

static const char *kPowerstate = "vendor.oculus.hardware.sensors_java@1.0::IPowerstate";
static const char *kCallback = "vendor.oculus.hardware.sensors_java@1.0::IPowerstateCallback";
static const char *TAG = "q1sleepd";
static int g_pipe[2];
static int g_act = 0;
static int g_verbose = 0;

#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, TAG, __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, TAG, __VA_ARGS__)

static int64_t now_ms(void)
{
	struct timespec ts;
	clock_gettime(CLOCK_MONOTONIC, &ts);
	return (int64_t)ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
}

/* The HAL calls this from a binder thread; hand the event to the main loop through a pipe. */
class PowerstateCallback : public BHwBinder {
protected:
	status_t onTransact(uint32_t code, const Parcel &data, Parcel *reply, uint32_t flags,
			    TransactCallback cb) override
	{
		if (code == 1) {
			if (!data.enforceInterface(kCallback)) {
				LOGE("callback: wrong interface token");
				return android::BAD_TYPE;
			}
			int32_t ev = data.readInt32();
			if (write(g_pipe[1], &ev, sizeof(ev)) != sizeof(ev))
				LOGE("event pipe write failed");
			return android::OK;
		}
		/* Base-interface calls (ping, interfaceChain...) are not answered: log-only first. */
		if (g_verbose)
			LOGI("callback: unhandled transaction %u", code);
		return BHwBinder::onTransact(code, data, reply, flags, cb);
	}
};

static sp<IBinder> get_powerstate(void)
{
	using android::hidl::manager::V1_0::IServiceManager;
	sp<IServiceManager> sm = IServiceManager::getService();
	if (sm == nullptr)
		return nullptr;
	auto r = sm->get(kPowerstate, "default");
	if (!r.isOk())
		return nullptr;
	sp<android::hidl::base::V1_0::IBase> base = r;
	if (base == nullptr)
		return nullptr;
	return android::hardware::toBinder<android::hidl::base::V1_0::IBase>(base);
}

static bool register_cb(const sp<IBinder> &remote, const sp<IBinder> &cb)
{
	Parcel data, reply;
	data.writeInterfaceToken(kPowerstate);
	data.writeStrongBinder(cb);
	status_t st = remote->transact(1, data, &reply, 0);
	if (st != android::OK) {
		LOGE("registerPowerstateCallback transact: %d", st);
		return false;
	}
	return true;
}

static void query_mounted(const sp<IBinder> &remote)
{
	/* isMounted(): logged as a raw reply size only; the bool sits after HIDL's status header. */
	Parcel data, reply;
	data.writeInterfaceToken(kPowerstate);
	status_t st = remote->transact(3, data, &reply, 0);
	LOGI("isMounted transact status %d, reply %zu bytes", st, reply.dataSize());
}

static void run(const char *cmd)
{
	LOGI("run: %s", cmd);
	if (system(cmd) != 0)
		LOGE("command failed: %s", cmd);
}

/* ovrstub takes its power state by signal: 1 mounted SIGUSR1, 2 unmounted SIGHUP, 3 standby SIGUSR2. */
static void tell_ovrstub(int sig)
{
	DIR *d = opendir("/proc");
	struct dirent *e;
	while (d && (e = readdir(d))) {
		char path[64], comm[64] = "";
		snprintf(path, sizeof(path), "/proc/%s/comm", e->d_name);
		FILE *f = fopen(path, "r");
		if (!f)
			continue;
		if (fgets(comm, sizeof(comm), f) && !strncmp(comm, "ovrstub", 7))
			kill(atoi(e->d_name), sig);
		fclose(f);
	}
	if (d)
		closedir(d);
}

static const char *sname(int s)
{
	static const char *n[] = {"?", "MOUNTED", "UNMOUNTED", "STANDBY", "WAITING_FOR_SLEEP"};
	return s >= 1 && s <= 4 ? n[s] : n[0];
}

static void apply(unsigned act, const q1_sm &sm)
{
	if (!act)
		return;
	LOGI("state %s%s%s%s deadline %lld", sname(sm.state),
	     act & Q1_ACT_SCREEN_SLEEP ? " [screen sleep]" : "",
	     act & Q1_ACT_SCREEN_WAKE ? " [screen wake]" : "",
	     act & Q1_ACT_NOTIFY ? " [notify]" : "", (long long)sm.deadline_ms);
	if (!g_act)
		return;
	if (act & Q1_ACT_SCREEN_SLEEP)
		run("input keyevent 223"); /* KEYCODE_SLEEP */
	if (act & Q1_ACT_SCREEN_WAKE)
		run("input keyevent 224"); /* KEYCODE_WAKEUP */
	if (act & Q1_ACT_NOTIFY) {
		if (sm.state == Q1_MOUNTED)
			tell_ovrstub(SIGUSR1);
		else if (sm.state == Q1_STANDBY)
			tell_ovrstub(SIGUSR2);
		else if (sm.state == Q1_UNMOUNTED)
			tell_ovrstub(SIGHUP);
	}
}

int main(int argc, char **argv)
{
	for (int i = 1; i < argc; i++) {
		if (!strcmp(argv[i], "-a"))
			g_act = 1;
		else if (!strcmp(argv[i], "-l"))
			g_act = 0;
		else if (!strcmp(argv[i], "-v"))
			g_verbose = 1;
	}
	char val[PROPERTY_VALUE_MAX];
	property_get("persist.q1.autosleep_s", val, "15");
	long secs = atol(val);
	property_get("persist.q1.autowake", val, "1");
	struct q1_sm sm;
	q1_sm_init(&sm, secs < 0 ? -1 : secs * 1000, atoi(val) != 0);
	LOGI("start: %s, autosleep %lds, autowake %d", g_act ? "ACT" : "log only", secs, sm.autowake);

	if (pipe(g_pipe)) {
		LOGE("pipe failed");
		return 1;
	}
	android::hardware::configureRpcThreadpool(1, false /* callerWillJoin */);

	sp<IBinder> remote;
	sp<PowerstateCallback> cb = new PowerstateCallback();
	for (;;) { /* the HAL may start after us, and restart: re-register */
		remote = get_powerstate();
		if (remote != nullptr && register_cb(remote, cb))
			break;
		LOGE("IPowerstate not ready, retrying in 2 s");
		sleep(2);
	}
	LOGI("registered with IPowerstate");
	query_mounted(remote);
	sm.deadline_ms = sm.autosleep_ms >= 0 ? now_ms() + sm.autosleep_ms : -1;

	for (;;) {
		int timeout = -1;
		if (sm.deadline_ms >= 0) {
			int64_t d = sm.deadline_ms - now_ms();
			timeout = d < 0 ? 0 : (int)d;
		}
		struct pollfd p = {g_pipe[0], POLLIN, 0};
		int n = poll(&p, 1, timeout);
		if (n > 0 && (p.revents & POLLIN)) {
			int32_t ev;
			if (read(g_pipe[0], &ev, sizeof(ev)) != sizeof(ev))
				continue;
			static const char *evn[] = {"system up", "system down", "prox on (put on)",
						    "prox off (taken off)"};
			LOGI("powerstate event %d: %s", ev, ev >= 0 && ev <= 3 ? evn[ev] : "unknown");
			enum q1_event map[] = {Q1_EV_SYSTEM_UP, Q1_EV_SYSTEM_DOWN, Q1_EV_PROX_ON,
					       Q1_EV_PROX_OFF};
			if (ev >= 0 && ev <= 3)
				apply(q1_sm_event(&sm, map[ev], now_ms()), sm);
		} else if (n == 0) {
			apply(q1_sm_event(&sm, Q1_EV_TIMER, now_ms()), sm);
			/* In log-only mode nothing confirms the screen, so WAITING runs out on its own. */
		}
	}
}
