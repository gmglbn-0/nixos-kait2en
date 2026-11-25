let
  models = {
    "MacBookPro15,1" = {
      gpu = "hybrid";
      touchbar = true;
      touchid = true;
      battery = true;
      butterflyKeyboard = true;
      dspProfile = "15_1";
    };
    "MacBookPro15,2" = {
      gpu = "integrated";
      touchbar = true;
      touchid = true;
      battery = true;
      butterflyKeyboard = true;
      dspProfile = "15_2";
    };
    "MacBookPro15,3" = {
      gpu = "hybrid";
      touchbar = true;
      touchid = true;
      battery = true;
      butterflyKeyboard = true;
      dspProfile = "15_3";
    };
    "MacBookPro15,4" = {
      gpu = "integrated";
      touchbar = true;
      touchid = true;
      battery = true;
      butterflyKeyboard = true;
      dspProfile = "15_4";
    };
    "MacBookPro16,1" = {
      gpu = "hybrid";
      touchbar = true;
      touchid = true;
      battery = true;
      butterflyKeyboard = false;
      dspProfile = "16_1";
    };
    "MacBookPro16,2" = {
      gpu = "integrated";
      touchbar = true;
      touchid = true;
      battery = true;
      butterflyKeyboard = false;
      dspProfile = "16_2";
    };
    "MacBookPro16,3" = {
      gpu = "integrated";
      touchbar = true;
      touchid = true;
      battery = true;
      butterflyKeyboard = false;
      dspProfile = "16_3";
    };
    "MacBookPro16,4" = {
      gpu = "hybrid";
      touchbar = true;
      touchid = true;
      battery = true;
      butterflyKeyboard = false;
      dspProfile = "16_4";
    };
    "MacBookAir8,1" = {
      gpu = "integrated";
      touchbar = false;
      touchid = true;
      battery = true;
      butterflyKeyboard = true;
      dspProfile = "8_1";
    };
    "MacBookAir8,2" = {
      gpu = "integrated";
      touchbar = false;
      touchid = true;
      battery = true;
      butterflyKeyboard = true;
      dspProfile = "8_2";
    };
    "MacBookAir9,1" = {
      gpu = "integrated";
      touchbar = false;
      touchid = true;
      battery = true;
      butterflyKeyboard = false;
      dspProfile = "9_1";
    };
    "Macmini8,1" = {
      gpu = "integrated";
      touchbar = false;
      touchid = false;
      battery = false;
      butterflyKeyboard = false;
      dspProfile = null;
    };
    "MacPro7,1" = {
      gpu = "discrete";
      touchbar = false;
      touchid = false;
      battery = false;
      butterflyKeyboard = false;
      dspProfile = null;
    };
    "iMacPro1,1" = {
      gpu = "discrete";
      touchbar = false;
      touchid = false;
      battery = false;
      butterflyKeyboard = false;
      dspProfile = "imacpro1_1";
    };
    "iMac20,1" = {
      gpu = "discrete";
      touchbar = false;
      touchid = false;
      battery = false;
      butterflyKeyboard = false;
      dspProfile = "imac20_1";
    };
    "iMac20,2" = {
      gpu = "discrete";
      touchbar = false;
      touchid = false;
      battery = false;
      butterflyKeyboard = false;
      dspProfile = null;
    };
  };

  autoDefaults = {
    gpu = "hybrid";
    touchbar = true;
    touchid = true;
    battery = true;
    butterflyKeyboard = false;
    dspProfile = null;
  };
in
{
  inherit models autoDefaults;

  getModel = model: if model == "auto" then autoDefaults else models.${model};
}
