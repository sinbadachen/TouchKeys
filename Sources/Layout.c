#include "Layout.h"
#include <math.h>
#include <stddef.h>

// Right edges measured against the photographed key field, x = 28...1378.
static const Key rows[6][16] = {
 {{159,53,"Esc"},{251,122,"F1"},{347,120,"F2"},{438,99,"F3"},{529,118,"F4"},{625,96,"F5"},{720,97,"F6"},{809,98,"F7"},{902,100,"F8"},{996,101,"F9"},{1090,109,"F10"},{1185,103,"F11"},{1280,111,"F12"},{1378,-1,"Eject"}},
 {{111,50,"`"},{204,18,"1"},{298,19,"2"},{390,20,"3"},{484,21,"4"},{578,23,"5"},{670,22,"6"},{763,26,"7"},{856,28,"8"},{949,25,"9"},{1045,29,"0"},{1138,27,"-"},{1230,24,"="},{1378,51,"Delete"}},
 {{160,48,"Tab"},{251,12,"Q"},{344,13,"W"},{438,14,"E"},{531,15,"R"},{622,17,"T"},{717,16,"Y"},{810,32,"U"},{903,34,"I"},{997,31,"O"},{1091,35,"P"},{1185,33,"["},{1278,30,"]"},{1378,42,"Backslash"}},
 {{182,57,"中/英"},{276,0,"A"},{369,1,"S"},{462,2,"D"},{555,3,"F"},{649,5,"G"},{741,4,"H"},{836,38,"J"},{928,40,"K"},{1021,37,"L"},{1115,41,";"},{1207,39,"'"},{1378,36,"Return"}},
 {{232,56,"Shift"},{324,6,"Z"},{416,7,"X"},{508,8,"C"},{601,9,"V"},{694,11,"B"},{788,45,"N"},{881,46,"M"},{975,43,","},{1068,47,"."},{1162,44,"/"},{1378,60,"Shift"}},
 {{115,63,"Fn"},{208,59,"Control"},{300,58,"Option"},{417,55,"Command"},{885,49,"Space"},{1004,54,"Command"},{1097,61,"Option"},{1189,123,"Left"},{1285,126,"Up"},{1378,124,"Right"}}
};
const Key *keyInRow(int row, int column, KeyRect *rect) {
    static const int edges[] = {0,88,180,272,364,456,550};
    static const Key down = {1285,125,"Down"};
    if (row < 0 || row >= 6 || column < 0 || column >= 16) return NULL;
    const Key *key = &rows[row][column];
    int left = column ? rows[row][column-1].right : 28;
    int top = edges[row], bottom = edges[row+1];
    if (row == 5 && column == 10) {
        key = &down;
        left = rows[5][7].right;
        top = 503;
    } else if (key->code == 126) {
        bottom = 503;
    }
    if (!key->right) return NULL;
    *rect = (KeyRect){(left-28)/1350., (550-bottom)/1100.,
                      (key->right-left)/1350., (bottom-top)/1100.};
    return key;
}
const Key *keyAt(double x, double y) {
    if (!(x >= 0 && x <= 1 && y >= 0 && y < .5)) return NULL;
    for (int row=0; row<6; row++) {
        KeyRect r;
        const Key *key;
        for (int col=0; (key=keyInRow(row,col,&r)); col++) {
            if (x >= r.x-1e-12 && x <= r.x+r.w+1e-12 &&
                y >= r.y && y < r.y+r.h) return key;
        }
    }
    return NULL;
}
static const Key *target(int i, KeyRect *r) {
    static const int positions[targetCount][2]={{0,1},{0,11},{5,1},{5,9}};
    return keyInRow(positions[i][0],positions[i][1],r);
}
TKPoint targetPoint(int i) {
    KeyRect r;
    target(i,&r);
    return (TKPoint){r.x+r.w/2,r.y+r.h/2};
}
const Key *targetKey(int i) {
    KeyRect r;
    return target(i,&r);
}

#include <IOKit/hidsystem/ev_keymap.h>
const SystemKey *systemKey(int code) {
    static const SystemKey controls[] = {
        {122, NX_KEYTYPE_BRIGHTNESS_DOWN, "Brightness down", 1},
        {120, NX_KEYTYPE_BRIGHTNESS_UP, "Brightness up", 1},
        {99, OpenMissionControl, "Mission Control", 0},
        {118, OpenLaunchpad, "Launchpad", 0},
        {98, NX_KEYTYPE_PREVIOUS, "Previous track", 0},
        {100, NX_KEYTYPE_PLAY, "Play/Pause", 0},
        {101, NX_KEYTYPE_NEXT, "Next track", 0},
        {109, NX_KEYTYPE_MUTE, "Mute", 0},
        {103, NX_KEYTYPE_SOUND_DOWN, "Volume down", 1},
        {111, NX_KEYTYPE_SOUND_UP, "Volume up", 1},
        {EjectPosition, NX_KEYTYPE_EJECT, "Eject", 0}
    };
    for (size_t i=0;i<sizeof(controls)/sizeof(*controls);i++)
        if (controls[i].code==code) return &controls[i];
    return NULL;
}
