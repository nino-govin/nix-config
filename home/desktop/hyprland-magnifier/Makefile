CXXFLAGS := -shared -fPIC -std=c++26 -O2 -Wall \
	$(shell pkg-config --cflags hyprland pixman-1 libdrm | sed 's#-I\([^ ]*/hyprland\)\($$\| \)#-I\1 -I\1/src #g')

ifeq ($(CXX),g++)
	CXXFLAGS += --no-gnu-unique
endif

all: magnifier.so

magnifier.so: src/main.cpp
	$(CXX) $(CXXFLAGS) $< -o $@

clean:
	rm -f magnifier.so
