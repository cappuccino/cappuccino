/*
    Loads the Aristo2 theme in ojtest.

    ojtest does not run CPApplicationMain, so the default theme is not loaded: the views only get the default values of
    their +themeAttributes. LoadAristo2Theme() loads the Aristo2.blend of the AppKit framework used by the test
    (with OBJJ_INCLUDE_PATHS=$CAPP_BUILD/Release: $CAPP_BUILD/Release/AppKit/Resources/Aristo2.blend) and returns a
    Promise resolved with the Aristo2 theme. The blend is loaded only once.

    The loading is asynchronous: OJTest awaits the async methods, so use it in an async -setUp, before creating the views
    (they get their theme when they are initialized):

        - (async void)setUp
        {
            [CPTheme setDefaultTheme:await LoadAristo2Theme()];
        }

    Note: there is no DOM in ojtest, so the text is not measured.
*/

@import <AppKit/CPTheme.j>
@import <AppKit/CPThemeBlend.j>
@import <AppKit/CPView.j>

var Aristo2ThemePromise = nil;

function LoadAristo2Theme()
{
    if (!Aristo2ThemePromise)
    {
        Aristo2ThemePromise = new Promise(function(resolve, reject)
        {
            var path = [[CPBundle bundleForClass:[CPView class]] pathForResource:@"Aristo2.blend"],
                blend = [[CPThemeBlend alloc] initWithContentsOfURL:path];

            [blend bundle]._bundle.addEventListener("error", function(anEvent)
            {
                reject(anEvent.error);
            });

            [blend loadWithDelegate:[_Aristo2ThemeBlendDelegate delegateWithBlock:function()
            {
                var theme = [CPTheme themeNamed:@"Aristo2"];

                if (theme)
                    resolve(theme);
                else
                    reject(new Error("Aristo2 theme not found in " + path));
            }]];
        });
    }

    return Aristo2ThemePromise;
}

@implementation _Aristo2ThemeBlendDelegate : CPObject
{
    Function _block;
}

+ (id)delegateWithBlock:(Function)aBlock
{
    var delegate = [[self alloc] init];
    delegate._block = aBlock;

    return delegate;
}

- (void)blendDidFinishLoading:(CPThemeBlend)aThemeBlend
{
    _block();
}

@end
