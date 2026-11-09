/* SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 catoastro contributors
 * Modified by catoastro contributors, 2026.
 * Recording harness: public polynomial APIs only, no replacement implementation.
 */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include "wcslib.h"

static double target(double x, double y, int degree) {
    double result = 0;
    for (int a = 0; a <= degree; ++a)
        for (int b = 0; b <= degree - a; ++b)
            result += ((3*a + 5*b) % 11 - 5) / 64.0 * pow(x,a) * pow(y,b);
    return result;
}
static void value(double x) {
    if (!isfinite(x)) { fprintf(stderr,"FAIL: non-finite polynomial result\n"); exit(2); }
    if (fabs(x) < 0.0000000005) x = 0;
    printf(" %.9f",x);
}
int main(void) {
    int group[2] = {1,1};
    int cases = 0;
    for (int degree = 1; degree <= WCS_INVMAXDEG; ++degree) {
        polystruct *poly = poly_init(group,2,&degree,1);
        if (!poly || poly->ncoeff != (degree+1)*(degree+2)/2) return 3;
        printf("DEG %d COEFF %d\n",degree,poly->ncoeff);
        int *powers = poly_powers(poly);
        printf("POWERS");
        for (int j=0;j<2*poly->ncoeff;++j) printf(" %d",powers[j]);
        printf("\n"); free(powers);
        for (int j=0;j<poly->ncoeff;++j) poly->coeff[j]=(j%9-4)/32.0;
        printf("SEEDED");
        for (int i=0;i<9;++i) {
            double pos[2]={(i-4)/4.0,((i*5)%9-4)/4.0};
            value(poly_func(poly,pos)); ++cases;
        }
        printf("\n");
        double shift[2]={0.125,-0.375};
        poly_addcste(poly,shift);
        printf("SHIFTED");
        for (int i=0;i<9;++i) {
            double pos[2]={(i-4)/4.0,((i*5)%9-4)/4.0};
            value(poly_func(poly,pos)); ++cases;
        }
        printf("\n");
        double points[288], values[144];
        for (int iy=0;iy<12;++iy) for(int ix=0;ix<12;++ix) {
            int j=12*iy+ix;
            points[2*j]=(ix-5.5)/4.0;
            points[2*j+1]=(iy-5.5)/4.0;
            values[j]=target(points[2*j],points[2*j+1],degree);
        }
        poly_fit(poly,points,values,NULL,144,NULL);
        printf("FITTED");
        for (int j=0;j<poly->ncoeff;++j) { value(poly->coeff[j]); ++cases; }
        printf("\nPREDICTED");
        for (int i=0;i<9;++i) {
            double pos[2]={(i-4)/4.0,((i*5)%9-4)/4.0};
            double actual=poly_func(poly,pos);
            if (fabs(actual-target(pos[0],pos[1],degree))>0.00000005) {
                fprintf(stderr,"FAIL: degree %d fit error %.17g\n",degree,actual-target(pos[0],pos[1],degree));return 4;
            }
            value(actual);++cases;
        }
        printf("\n");poly_end(poly);
    }
    printf("PASS: polynomial degrees 1..9; %d recorded scalar observations\n",cases);
    return cases==462 ? 0 : 5;
}
