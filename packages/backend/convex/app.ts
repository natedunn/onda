import { query } from "./_generated/server";
import { requireUserId } from "./users";

function minimumIosBuild() {
	const value = process.env.MINIMUM_ONDA_IOS_BUILD?.trim();
	return value || null;
}

function isDeveloper(userId: string) {
	const raw = process.env.DEVELOPER_USER_IDS?.trim();
	if (!raw) return false;
	return raw
		.split(",")
		.map((id) => id.trim())
		.includes(userId);
}

/**
 * What native apps need from this deployment before anything else, asked
 * before sign-in. Holds no user data, only deployment settings.
 *
 * `minimumOndaIosBuild`: the oldest iOS build still served (env
 * `MINIMUM_ONDA_IOS_BUILD`, docs/release.md "Installed app builds").
 * Null when unset. Fields are only ever added here.
 */
export const requirements = query({
	args: {},
	handler: async () => ({
		minimumOndaIosBuild: minimumIosBuild(),
	}),
});

/** Whether the signed-in user is in `DEVELOPER_USER_IDS` (shows Debug in release builds). */
export const developer = query({
	args: {},
	handler: async (ctx) => isDeveloper(await requireUserId(ctx)),
});
