 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 
 

package com.godot.game;

import org.godotengine.godot.GodotActivity;

import android.os.Bundle;

import androidx.core.splashscreen.SplashScreen;

 



public class GodotApp extends GodotActivity {
	@Override
	public void onCreate(Bundle savedInstanceState) {
		SplashScreen.installSplashScreen(this);
		super.onCreate(savedInstanceState);
	}
}
