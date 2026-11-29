## Ruby 4.0.10, interpreter
| Body | objects base → head (fix) | ns base | head | fix | head/base | fix/base |
|---|---|---:|---:|---:|---:|---:|
| read keys with suffixes | 13.00 → 10.00 (10.00) | 4129 | 3516 | 3749 | 0.852 | 0.908 |
| read a missing key as a method | 3.00 → 3.00 (3.00) | 878 | 770 | 764 | 0.877 | 0.870 |
| write a new key as a method | 5.00 → 4.00 (4.00) | 2110 | 1801 | 1888 | 0.853 | 0.895 |
| overwrite a key as a method | 5.00 → 4.00 (4.00) | 2300 | 1951 | 2031 | 0.848 | 0.883 |
| respond_to? key, suffix, missing | 1.00 → 0.00 (0.00) | 1275 | 971 | 1046 | 0.762 | 0.821 |
| strict: read a suffixed key | 8.00 → 6.00 (6.00) | 2063 | 1749 | 1891 | 0.848 | 0.917 |
| Mash.new: a nested JSON response | 21.05 → 21.05 (21.05) | 59458 | 56097 | 56416 | 0.943 | 0.949 |
| Mash#dup: a nested Mash | 20.04 → 20.04 (20.04) | 60093 | 56146 | 57352 | 0.934 | 0.954 |

## Ruby 4.0.10, yjit
| Body | objects base → head (fix) | ns base | head | fix | head/base | fix/base |
|---|---|---:|---:|---:|---:|---:|
| read keys with suffixes | 13.00 → 10.00 (10.00) | 2404 | 2020 | 2192 | 0.840 | 0.912 |
| read a missing key as a method | 3.00 → 3.00 (3.00) | 743 | 532 | 556 | 0.716 | 0.748 |
| write a new key as a method | 5.00 → 4.00 (4.00) | 1111 | 1063 | 1114 | 0.956 | 1.003 |
| overwrite a key as a method | 5.00 → 4.00 (4.00) | 1243 | 1273 | 1321 | 1.024 | 1.063 |
| respond_to? key, suffix, missing | 1.00 → 0.00 (0.00) | 655 | 543 | 603 | 0.829 | 0.921 |
| strict: read a suffixed key | 8.00 → 6.00 (6.00) | 1104 | 1104 | 1269 | 1.000 | 1.149 |
| Mash.new: a nested JSON response | 25.05 → 25.05 (25.05) | 25648 | 23749 | 24212 | 0.926 | 0.944 |
| Mash#dup: a nested Mash | 24.04 → 24.04 (24.04) | 26674 | 24853 | 25313 | 0.932 | 0.949 |

## Ruby 4.0.10, zjit
| Body | objects base → head (fix) | ns base | head | fix | head/base | fix/base |
|---|---|---:|---:|---:|---:|---:|
| read keys with suffixes | 13.00 → 10.00 (10.00) | 3886 | 3114 | 3464 | 0.801 | 0.892 |
| read a missing key as a method | 3.00 → 3.00 (3.00) | 897 | 773 | 771 | 0.862 | 0.860 |
| write a new key as a method | 5.00 → 4.00 (4.00) | 2241 | 1838 | 1948 | 0.820 | 0.869 |
| overwrite a key as a method | 5.00 → 4.00 (4.00) | 2403 | 2010 | 2106 | 0.836 | 0.876 |
| respond_to? key, suffix, missing | 1.00 → 0.00 (0.00) | 1388 | 1035 | 1096 | 0.745 | 0.789 |
| strict: read a suffixed key | 8.00 → 6.00 (6.00) | 2108 | 1740 | 1909 | 0.825 | 0.905 |
| Mash.new: a nested JSON response | 25.05 → 25.05 (25.05) | 57743 | 52342 | 53148 | 0.906 | 0.920 |
| Mash#dup: a nested Mash | 24.04 → 24.04 (24.04) | 58757 | 53324 | 54136 | 0.908 | 0.921 |

## Ruby master, interpreter
| Body | objects base → head (fix) | ns base | head | fix | head/base | fix/base |
|---|---|---:|---:|---:|---:|---:|
| read keys with suffixes | 13.00 → 10.00 (10.00) | 3750 | 3240 | 3444 | 0.864 | 0.919 |
| read a missing key as a method | 2.00 → 2.00 (2.00) | 794 | 669 | 660 | 0.843 | 0.832 |
| write a new key as a method | 5.00 → 4.00 (4.00) | 2115 | 1800 | 1862 | 0.851 | 0.881 |
| overwrite a key as a method | 4.00 → 3.00 (3.00) | 2099 | 1847 | 1928 | 0.880 | 0.918 |
| respond_to? key, suffix, missing | 1.00 → 0.00 (0.00) | 1163 | 972 | 1042 | 0.836 | 0.895 |
| strict: read a suffixed key | 8.00 → 6.00 (6.00) | 1926 | 1608 | 1744 | 0.835 | 0.905 |
| Mash.new: a nested JSON response | 19.02 → 19.02 (19.02) | 61185 | 57151 | 58455 | 0.934 | 0.955 |
| Mash#dup: a nested Mash | 18.02 → 18.02 (18.02) | 61465 | 57918 | 58241 | 0.942 | 0.948 |

## Ruby master, yjit
| Body | objects base → head (fix) | ns base | head | fix | head/base | fix/base |
|---|---|---:|---:|---:|---:|---:|
| read keys with suffixes | 13.00 → 10.00 (10.00) | 2172 | 1868 | 2034 | 0.860 | 0.936 |
| read a missing key as a method | 2.00 → 2.00 (2.00) | 710 | 470 | 463 | 0.663 | 0.652 |
| write a new key as a method | 5.00 → 4.00 (4.00) | 1325 | 1232 | 1330 | 0.930 | 1.004 |
| overwrite a key as a method | 4.00 → 3.00 (3.00) | 1221 | 1224 | 1289 | 1.003 | 1.056 |
| respond_to? key, suffix, missing | 1.00 → 0.00 (0.00) | 682 | 612 | 678 | 0.898 | 0.993 |
| strict: read a suffixed key | 8.00 → 6.00 (6.00) | 1031 | 1124 | 1257 | 1.090 | 1.220 |
| Mash.new: a nested JSON response | 23.02 → 23.02 (23.02) | 27719 | 25741 | 26711 | 0.929 | 0.964 |
| Mash#dup: a nested Mash | 22.02 → 22.02 (22.02) | 28294 | 26132 | 27153 | 0.924 | 0.960 |

## Ruby master, zjit
| Body | objects base → head (fix) | ns base | head | fix | head/base | fix/base |
|---|---|---:|---:|---:|---:|---:|
| read keys with suffixes | 13.00 → 10.00 (10.00) | 2052 | 1637 | 1712 | 0.798 | 0.834 |
| read a missing key as a method | 2.00 → 2.00 (2.00) | 632 | 510 | 513 | 0.808 | 0.813 |
| write a new key as a method | 5.00 → 4.00 (4.00) | 1547 | 1266 | 1292 | 0.819 | 0.835 |
| overwrite a key as a method | 4.00 → 3.00 (3.00) | 1344 | 1002 | 1048 | 0.746 | 0.780 |
| respond_to? key, suffix, missing | 1.00 → 0.00 (0.00) | 908 | 646 | 658 | 0.711 | 0.725 |
| strict: read a suffixed key | 8.00 → 6.00 (6.00) | 1362 | 1085 | 1198 | 0.796 | 0.879 |
| Mash.new: a nested JSON response | 19.02 → 19.02 (19.02) | 35088 | 29095 | 28821 | 0.829 | 0.821 |
| Mash#dup: a nested Mash | 18.02 → 18.02 (18.02) | 36633 | 29675 | 29734 | 0.810 | 0.812 |

