#include <amxmodx>
#include <amxmisc>

#define PLUGIN_NAME    "KZ Slow Motion Menu"
#define PLUGIN_VERSION "1.0"
#define PLUGIN_AUTHOR  "Custom"

new bool:g_bSlowMo = false;

// 预设的倍率档位（0.05倍 到 5.0倍）
new const Float:g_fScales[] = {0.05, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0, 1.5, 2.0, 3.0, 5.0};
new g_iScaleIndex = 5; // 默认指向索引 5，即 0.5倍速

public plugin_init() {
    register_plugin(PLUGIN_NAME, PLUGIN_VERSION, PLUGIN_AUTHOR);

    // 注册聊天命令
    register_clcmd("say /slowdown", "cmdSlowdownMenu");
    register_clcmd("say_team /slowdown", "cmdSlowdownMenu");
}

public cmdSlowdownMenu(id) {
    // 仅允许拥有管理员权限或本地测试者使用（避免普通玩家乱开）
    if (!(get_user_flags(id) & ADMIN_KICK)) {
        client_print(id, print_chat, "[KZ] 您没有权限使用此命令。");
        return PLUGIN_HANDLED;
    }

    show_slowdown_menu(id);
    return PLUGIN_HANDLED;
}

public show_slowdown_menu(id) {
    new menu = menu_create("\yKZ 慢动作控制菜单", "menu_handler");

    new szTemp[64];

    // 选项 1：开关慢动作
    formatex(szTemp, charsmax(szTemp), "慢动作模式: %s", g_bSlowMo ? "\y[已开启]" : "\r[已关闭]");
    menu_additem(menu, szTemp, "1");

    // 选项 2：设置倍率
    formatex(szTemp, charsmax(szTemp), "当前倍率: \y[%.1fx]", g_fScales[g_iScaleIndex]);
    menu_additem(menu, szTemp, "2");

    // 选项 0：关闭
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
            g_bSlowMo = !g_bSlowMo;
            apply_slowmotion();
            client_print(id, print_chat, "[KZ] 慢动作模式已 %s", g_bSlowMo ? "开启" : "关闭");
        }
        case 2: {
            g_iScaleIndex++;
            if (g_iScaleIndex >= sizeof(g_fScales)) {
                g_iScaleIndex = 0; // 循环回到 0.1
            }
            if (g_bSlowMo) {
                apply_slowmotion();
            }
            client_print(id, print_chat, "[KZ] 慢动作倍率已设置为: %.1fx", g_fScales[g_iScaleIndex]);
        }
    }

    menu_destroy(menu);

    // 重新打开菜单，方便连续调节
    show_slowdown_menu(id);
    return PLUGIN_HANDLED;
}

apply_slowmotion() {
    if (!g_bSlowMo) {
        // 恢复正常速度 (0.0 代表由引擎动态控制)
        set_cvar_float("host_framerate", 0.0);
    } else {
        // 在 GoldSrc 引擎中，标准帧时间约为 0.01 秒（相当于服务器 100 FPS）。
        // host_framerate 通过固定每帧模拟的物理时间来实现变速。
        // 例如：0.01 * 0.5 = 0.005 秒，游戏物理速度会减慢一半。
        set_cvar_float("host_framerate", 0.01 * g_fScales[g_iScaleIndex]);
    }
}

// 插件卸载或地图切换时，自动恢复正常游戏速度
public plugin_end() {
    set_cvar_float("host_framerate", 0.0);
}