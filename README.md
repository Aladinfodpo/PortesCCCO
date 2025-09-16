# portesCCCO
A Flutter project for imbricating pieces inside given size sheets. App is using heuristics to find best fit and if needed the brute force approach can be used. The final result optimises area used and leftovers compactness.

![Alt text](/screenshot.png)

# Heuristics explanation:

One first build is tried by sorting each piece by area, and forcing each piece where it would fit. We start at the top left corner and each time a piece is placed, some boxes are created both at its right and below it. Also whener we want to finish a tile and add one new, we "brute force"check if any piece would fit at any piece corners oriented to the right and top. Some measure is kept tracked, having the number of tile required as the main focus and a second objective is the compactness of the leftovers. First attempt was to have the leftovers the more useful for the next use, new one is the largest rectangle.

When this first fit is made, we attempt several other (k*npPiece) where each time we wanna put a piece in a free space we randomize the behavior. The randomness is based on the opposite of the potential occupancy of the free space. The more a piece would fill the spot, the more likely it is to be chosen. We also always add the possibility to leave this space free, it will be reused if other free space will merge with it. With this new possibilities, we choose the arrangement that minimizes the measure defined above. 

