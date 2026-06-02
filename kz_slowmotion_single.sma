#include <amxmodx>
#include <amxmisc>
#include <fakemeta>

#define PLUGIN_NAME    "KZ Individual Slow Motion"
#define PLUGIN_VERSION "1.2"
#define PLUGIN_AUTHOR  "Custom"

// 手动定义 UserCmd 偏移量，防止因不同版本 AMXX 头文件拼写差异导致编译失败
#if !defined UC_Forwardmove
    #define UC_Forwardmove 7
#endif
#if !defined UC_Sidemove
    #define UC_Sidemove 8
#endif
#if !defined UC_Upmove
    #define UC_Upmove 9
#endif

new bool:g_bPlayerSlowMo[33] = {false, ...};
new g_iPlayerScaleIndex[33] = {5, ...}; // 默认指向索引 5，即 0.5倍速

// 预设的倍率档位（0.05倍 到 5.0倍）
new const Float:g_fScales[] = {0.05, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0, 1.5, 2.0, 3.0, 5.0};

new g_iOldFlags[33];

public plugin_init() {
    register_plugin(PLUGIN_NAME, PLUGIN_VERSION, PLUGIN_AUTHOR);

    register_clcmd("say /slowdownsingle", "cmdSlowdownMenu");
    register_clcmd("say_team /slowdownsingle", "cmdSlowdownMenu");

    register_forward(FM_CmdStart, "fw_CmdStart");
}

// 自动兼容旧版 1.8.2 和新版 1.8.3+ 的断开连接回调函数，消除警告
#if AMXX_VERSION_NUM >= 183
public client_disconnected(id) {
    g_bPlayerSlowMo[id] = false;
    g_iPlayerScaleIndex[id] = 5;
}
#else
public client_disconnect(id) {
    g_bPlayerSlowMo[id] = false;
    g_iPlayerScaleIndex[id] = 5;
}
#endif

public cmdSlowdownMenu(id) {
    if (!(get_user_flags(id) & ADMIN_KICK)) {
        client_print(id, print_chat, "[KZ] 您没有权限使用此命令。");
        return PLUGIN_HANDLED;
    }

    show_slowdown_menu(id);
    return PLUGIN_HANDLED;
}

public show_slowdown_menu(id) {
    new menu = menu_create("\yKZ 个人慢动作控制菜单", "menu_handler");

    new szTemp[64];

    formatex(szTemp, charsmax(szTemp), "慢动作模式: %s", g_bPlayerSlowMo[id] ? "\y[已开启]" : "\r[已关闭]");
    menu_additem(menu, szTemp, "1");

    formatex(szTemp, charsmax(szTemp), "当前倍率: \y[%.2fx]", g_fScales[g_iPlayerScaleIndex[id]]);
    menu_additem(menu, szTemp, "2");

    menu_setprop(menu, MPROP_EXITNAME, "关闭菜单");
    menu_display(id, menu, 0);
}

public menu_handler(id, menu, item) {
    if (item == MENU_EXIT) {
        menu_destroy(menu);
        return PLUGIN_HANDLED;
    }

    new data[6], iName[64];
    new access, callback;
    menu_item_getinfo(menu, item, access, data, charsmax(data), iName, charsmax(iName), callback);
    new key = str_to_num(data);

    switch (key) {
        case 1: {
            g_bPlayerSlowMo[id] = !g_bPlayerSlowMo[id];
            apply_player_slowmo(id);
            if (g_bPlayerSlowMo[id]) {
                client_print(id, print_chat, "[KZ] 个人慢动作已开启。提示: 请在控制台输入 cl_predict 0 以防画面抖动。");
            } else {
                client_print(id, print_chat, "[KZ] 个人慢动作已关闭。提示: 可输入 cl_predict 1 恢复默认预测。");
            }
        }
        case 2: {
            g_iPlayerScaleIndex[id]++;
            if (g_iPlayerScaleIndex[id] >= sizeof(g_fScales)) {
                g_iPlayerScaleIndex[id] = 0;
            }
            if (g_bPlayerSlowMo[id]) {
                apply_player_slowmo(id);
            }
            client_print(id, print_chat, "[KZ] 您的个人慢动作倍率已设置为: %.2fx", g_fScales[g_iPlayerScaleIndex[id]]);
        }
    }

    menu_destroy(menu);
    show_slowdown_menu(id);
    return PLUGIN_HANDLED;
}

public apply_player_slowmo(id) {
    if (!is_user_alive(id)) return;

    if (!g_bPlayerSlowMo[id]) {
        set_pev(id, pev_gravity, 1.0);
    } else {
        new Float:fScale = g_fScales[g_iPlayerScaleIndex[id]];
        set_pev(id, pev_gravity, fScale * fScale);
    }
}

public fw_CmdStart(id, uc_handle, random_seed) {
    if (!is_user_alive(id) || !g_bPlayerSlowMo[id]) return FMRES_IGNORED;

    new Float:fScale = g_fScales[g_iPlayerScaleIndex[id]];

    new Float:flForward, Float:flSide, Float:flUp;
    get_uc(uc_handle, UC_Forwardmove, flForward);
    get_uc(uc_handle, UC_Sidemove, flSide);
    get_uc(uc_handle, UC_Upmove, flUp);

    set_uc(uc_handle, UC_Forwardmove, flForward * fScale);
    set_uc(uc_handle, UC_Sidemove, flSide * fScale);
    set_uc(uc_handle, UC_Upmove, flUp * fScale);

    return FMRES_HANDLED;
}

public client_PreThink(id) {
    if (!is_user_alive(id) || !g_bPlayerSlowMo[id]) return;

    new Float:fScale = g_fScales[g_iPlayerScaleIndex[id]];
    new iFlags = pev(id, pev_flags);
    new iOldFlags = g_iOldFlags[id];

    if ((iOldFlags & FL_ONGROUND) && !(iFlags & FL_ONGROUND)) {
        new Float:vVel[3];
        pev(id, pev_velocity, vVel);

        if (vVel[2] > 0.0) {
            vVel[2] *= fScale;
            set_pev(id, pev_velocity, vVel);
        }
    }
    g_iOldFlags[id] = iFlags;
}

public plugin_end() {
    for (new i = 1; i <= 32; i++) {
        if (is_user_connected(i)) {
            set_pev(i, pev_gravity, 1.0);
        }
    }
}