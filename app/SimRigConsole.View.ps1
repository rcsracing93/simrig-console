#requires -Version 7.0
<#
    SimRigConsole.View.ps1

    XAML and view functions for SimRig Console v4.0. This file holds only
    presentation: it parses the XAML, exposes named elements, and updates
    them from plain values the controller passes in. It never calls
    Engine, Probe or Actions functions, and never reads or writes system
    state. Every function is safe to call before the window exists or
    with a name that is not in the XAML - it logs to the verbose stream
    and returns.
#>

Set-StrictMode -Version 3.0

# ---------------------------------------------------------------------------
# XAML
# ---------------------------------------------------------------------------

$script:ConsoleXaml = @'
<Window
    xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
    Title="SimRig Console"
    ThemeMode="System"
    MinWidth="900"
    MinHeight="620"
    Width="1100"
    Height="760">

    <Window.Resources>

        <Style x:Key="BadgeTextStyle" TargetType="TextBlock">
            <Setter Property="FontSize" Value="11" />
            <Setter Property="FontWeight" Value="SemiBold" />
            <Setter Property="VerticalAlignment" Value="Center" />
            <Setter Property="HorizontalAlignment" Value="Center" />
            <Setter Property="Foreground" Value="{DynamicResource TextFillColorPrimaryBrush}" />
        </Style>

        <Style x:Key="BadgeBorderStyle" TargetType="Border">
            <Setter Property="CornerRadius" Value="8" />
            <Setter Property="Padding" Value="8,2" />
            <Setter Property="HorizontalAlignment" Value="Right" />
            <Setter Property="Background" Value="{DynamicResource CardStrokeColorDefaultBrush}" />
            <Style.Triggers>
                <DataTrigger Binding="{Binding Verdict}" Value="Pass">
                    <Setter Property="Background" Value="{DynamicResource SystemFillColorSuccessBackgroundBrush}" />
                </DataTrigger>
                <DataTrigger Binding="{Binding Verdict}" Value="Match">
                    <Setter Property="Background" Value="{DynamicResource SystemFillColorSuccessBackgroundBrush}" />
                </DataTrigger>
                <DataTrigger Binding="{Binding Verdict}" Value="OK">
                    <Setter Property="Background" Value="{DynamicResource SystemFillColorSuccessBackgroundBrush}" />
                </DataTrigger>
                <DataTrigger Binding="{Binding Verdict}" Value="Fail">
                    <Setter Property="Background" Value="{DynamicResource SystemFillColorCriticalBackgroundBrush}" />
                </DataTrigger>
                <DataTrigger Binding="{Binding Verdict}" Value="Revert">
                    <Setter Property="Background" Value="{DynamicResource SystemFillColorCriticalBackgroundBrush}" />
                </DataTrigger>
                <DataTrigger Binding="{Binding Verdict}" Value="Warn">
                    <Setter Property="Background" Value="{DynamicResource SystemFillColorCautionBackgroundBrush}" />
                </DataTrigger>
                <DataTrigger Binding="{Binding Verdict}" Value="Note">
                    <Setter Property="Background" Value="{DynamicResource SystemFillColorCautionBackgroundBrush}" />
                </DataTrigger>
                <DataTrigger Binding="{Binding Verdict}" Value="Manual">
                    <Setter Property="Background" Value="{DynamicResource SystemFillColorAttentionBackgroundBrush}" />
                </DataTrigger>
                <DataTrigger Binding="{Binding Verdict}" Value="Info">
                    <Setter Property="Background" Value="{DynamicResource SystemFillColorAttentionBackgroundBrush}" />
                </DataTrigger>
                <DataTrigger Binding="{Binding Verdict}" Value="Waiting">
                    <Setter Property="Background" Value="{DynamicResource SystemFillColorAttentionBackgroundBrush}" />
                </DataTrigger>
                <DataTrigger Binding="{Binding Verdict}" Value="Skipped">
                    <Setter Property="Background" Value="{DynamicResource SystemFillColorAttentionBackgroundBrush}" />
                </DataTrigger>
            </Style.Triggers>
        </Style>

        <Style x:Key="BadgeBorderSeverityStyle" TargetType="Border" BasedOn="{StaticResource BadgeBorderStyle}">
            <Style.Triggers>
                <DataTrigger Binding="{Binding Severity}" Value="OK">
                    <Setter Property="Background" Value="{DynamicResource SystemFillColorSuccessBackgroundBrush}" />
                </DataTrigger>
                <DataTrigger Binding="{Binding Severity}" Value="Revert">
                    <Setter Property="Background" Value="{DynamicResource SystemFillColorCriticalBackgroundBrush}" />
                </DataTrigger>
                <DataTrigger Binding="{Binding Severity}" Value="Note">
                    <Setter Property="Background" Value="{DynamicResource SystemFillColorCautionBackgroundBrush}" />
                </DataTrigger>
                <DataTrigger Binding="{Binding Severity}" Value="Warn">
                    <Setter Property="Background" Value="{DynamicResource SystemFillColorCautionBackgroundBrush}" />
                </DataTrigger>
                <DataTrigger Binding="{Binding Severity}" Value="Info">
                    <Setter Property="Background" Value="{DynamicResource SystemFillColorAttentionBackgroundBrush}" />
                </DataTrigger>
            </Style.Triggers>
        </Style>

        <Style x:Key="CardBorderStyle" TargetType="Border">
            <Setter Property="Background" Value="{DynamicResource CardBackgroundFillColorDefaultBrush}" />
            <Setter Property="BorderBrush" Value="{DynamicResource CardStrokeColorDefaultBrush}" />
            <Setter Property="BorderThickness" Value="1" />
            <Setter Property="CornerRadius" Value="4" />
            <Setter Property="Padding" Value="14,10" />
            <Setter Property="Margin" Value="0,0,0,6" />
        </Style>

        <Style x:Key="MonoTextStyle" TargetType="TextBlock">
            <Setter Property="FontFamily" Value="Cascadia Mono, Consolas" />
            <Setter Property="FontSize" Value="12" />
            <Setter Property="Foreground" Value="{DynamicResource TextFillColorPrimaryBrush}" />
        </Style>

        <!-- The shield on every control that raises a UAC prompt: the Windows UX rule
             for elevation, and the beta.1 review's section 3. It is a ContentTemplate
             rather than a Style, because the accent style is set at run time by
             Show-ButtonSet and a button has only one Style - a locally set
             ContentTemplate survives that change. Content stays a plain string, so the
             string table and the label tests keep working. -->
        <DataTemplate x:Key="ShieldContentTemplate">
            <StackPanel Orientation="Horizontal">
                <TextBlock Text="&#xEA18;" FontFamily="Segoe Fluent Icons" FontSize="14"
                           Margin="0,0,6,0" VerticalAlignment="Center" />
                <TextBlock Text="{Binding}" VerticalAlignment="Center" />
            </StackPanel>
        </DataTemplate>

        <DataTemplate x:Key="ToolRowTemplate">
            <Border Style="{StaticResource CardBorderStyle}">
                <Grid>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*" />
                        <ColumnDefinition Width="Auto" />
                    </Grid.ColumnDefinitions>
                    <StackPanel Grid.Column="0">
                        <TextBlock Text="{Binding Name}" FontWeight="SemiBold" Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                        <TextBlock Text="{Binding Detail}" FontSize="12" Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                        <TextBlock Text="{Binding Value}" FontSize="11" Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    </StackPanel>
                    <Button x:Name="BtnInstallTool" Grid.Column="1" Content="{Binding InstallLabel}"
                            Tag="{Binding Source}"
                            Visibility="{Binding InstallVisibility}"
                            AutomationProperties.Name="{Binding InstallAutomationName}" />
                </Grid>
            </Border>
        </DataTemplate>

        <DataTemplate x:Key="CheckRowTemplate">
            <Border Style="{StaticResource CardBorderStyle}">
                <Grid>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*" />
                        <ColumnDefinition Width="Auto" />
                        <ColumnDefinition Width="Auto" />
                    </Grid.ColumnDefinitions>
                    <StackPanel Grid.Column="0" VerticalAlignment="Center">
                        <TextBlock Text="{Binding Name}" FontSize="13" FontWeight="SemiBold"
                                   Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                        <TextBlock Text="{Binding Detail}" FontSize="12" TextWrapping="Wrap"
                                   Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    </StackPanel>
                    <TextBlock Grid.Column="1" Text="{Binding Value}" Style="{StaticResource MonoTextStyle}"
                               Margin="10,0" VerticalAlignment="Center" HorizontalAlignment="Right" />
                    <Border Grid.Column="2" Style="{StaticResource BadgeBorderStyle}" VerticalAlignment="Center">
                        <TextBlock Text="{Binding Verdict}" Style="{StaticResource BadgeTextStyle}" />
                    </Border>
                </Grid>
            </Border>
        </DataTemplate>

        <DataTemplate x:Key="TimelineRowTemplate">
            <Border Style="{StaticResource CardBorderStyle}">
                <Grid>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="Auto" />
                        <ColumnDefinition Width="*" />
                        <ColumnDefinition Width="Auto" />
                    </Grid.ColumnDefinitions>
                    <TextBlock Grid.Column="0" Text="{Binding Time}" Style="{StaticResource MonoTextStyle}"
                               VerticalAlignment="Center" Margin="0,0,10,0" />
                    <TextBlock Grid.Column="1" Text="{Binding Message}" FontSize="12"
                               Foreground="{DynamicResource TextFillColorPrimaryBrush}"
                               VerticalAlignment="Center" TextWrapping="Wrap" />
                    <Border Grid.Column="2" Style="{StaticResource BadgeBorderSeverityStyle}" VerticalAlignment="Center">
                        <TextBlock Text="{Binding Severity}" Style="{StaticResource BadgeTextStyle}" />
                    </Border>
                </Grid>
            </Border>
        </DataTemplate>

        <DataTemplate x:Key="SideKeyRowTemplate">
            <Grid Margin="0,0,0,6">
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*" />
                    <ColumnDefinition Width="Auto" />
                </Grid.ColumnDefinitions>
                <TextBlock Grid.Column="0" Text="{Binding Key}" FontSize="12"
                           Foreground="{DynamicResource TextFillColorTertiaryBrush}" />
                <TextBlock Grid.Column="1" Text="{Binding Value}" Style="{StaticResource MonoTextStyle}"
                           HorizontalAlignment="Right" />
            </Grid>
        </DataTemplate>

        <!-- Design C (beta.2 P5): the one main button is a dark pill that follows the theme (the primary text colour
             as its fill, the solid page colour as its text), the secondary actions are plain links, and the Windows-state
             button of the status bar is a small outlined pill.
             RIG-RESULT-P8 (2026-12-01) finding 4: the text was the CARD colour, which is a translucent white (70 percent): over the near-black pill
             it came out as grey 185 on 27 (8.8 to 1; the design C reference has white on 1C1917, 17 to 1). The solid page colour has no alpha:
             about 243 on 27 in the light theme (15.6 to 1), and the dark text on the light pill in the dark theme. -->
        <Style x:Key="MainButtonStyle" TargetType="Button">
            <Setter Property="Background" Value="{DynamicResource TextFillColorPrimaryBrush}" />
            <Setter Property="Foreground" Value="{DynamicResource SolidBackgroundFillColorBaseBrush}" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}" CornerRadius="30"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Opacity" Value="0.85" />
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="Bd" Property="Opacity" Value="0.4" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="LinkButtonStyle" TargetType="Button">
            <Setter Property="Background" Value="Transparent" />
            <Setter Property="Foreground" Value="{DynamicResource AccentFillColorDefaultBrush}" />
            <Setter Property="FontSize" Value="15" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border Background="{TemplateBinding Background}" Padding="4,2">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.7" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="PillButtonStyle" TargetType="Button">
            <Setter Property="Background" Value="{DynamicResource CardBackgroundFillColorDefaultBrush}" />
            <Setter Property="Foreground" Value="{DynamicResource TextFillColorPrimaryBrush}" />
            <Setter Property="Cursor" Value="Hand" />
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border Background="{TemplateBinding Background}" CornerRadius="14" Padding="10,4"
                                BorderThickness="1" BorderBrush="{DynamicResource ControlStrokeColorDefaultBrush}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
                        </Border>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

    </Window.Resources>

    <Grid>
    <Grid Margin="24,4,24,22">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto" />
            <RowDefinition Height="Auto" />
            <RowDefinition Height="Auto" />
            <RowDefinition Height="*" />
            <RowDefinition Height="Auto" />
        </Grid.RowDefinitions>

        <!-- Heading row -->
        <Grid Grid.Row="0" Margin="0,0,0,14">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*" />
                <ColumnDefinition Width="Auto" />
                <ColumnDefinition Width="Auto" />
            </Grid.ColumnDefinitions>
            <StackPanel Grid.Column="0" Visibility="Collapsed">
                <TextBlock x:Name="TxtTitle" Text="SimRig Console" FontSize="28" FontWeight="SemiBold"
                           Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                <!-- RF-3c. One line. A subtitle that does not fit ends with "..." and is
                     not cut in the middle of a letter. The texts are short: a subtitle
                     says a count, and the rows say the names. -->
                <TextBlock x:Name="TxtSubtitle" FontSize="13" TextTrimming="CharacterEllipsis"
                           Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
            </StackPanel>
            <StackPanel Grid.Column="1" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,0,16,0">
                <TextBlock x:Name="TxtRig" FontSize="12" HorizontalAlignment="Right"
                           Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                <TextBlock x:Name="TxtSession" FontSize="12" HorizontalAlignment="Right"
                           Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
            </StackPanel>
            <Button x:Name="BtnMore" Grid.Column="2" HorizontalAlignment="Right" VerticalAlignment="Top"
                    Style="{StaticResource LinkButtonStyle}" Margin="0,0,-4,0" />
        </Grid>

        <!-- Stepper -->
        <UniformGrid Grid.Row="1" Rows="1" Columns="5" Margin="0,0,0,14" Visibility="Collapsed">
            <Border x:Name="Step1" BorderThickness="0" Margin="0,0,4,0">
                <Grid>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="*" />
                        <RowDefinition Height="3" />
                    </Grid.RowDefinitions>
                    <StackPanel Grid.Row="0" Margin="8,6">
                        <TextBlock x:Name="StepText1" Text="Waiting" FontSize="11"
                                   Foreground="{DynamicResource TextFillColorTertiaryBrush}" />
                        <TextBlock Text="Preflight" FontSize="13" FontWeight="SemiBold"
                                   Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    </StackPanel>
                    <Border Grid.Row="1" Background="{DynamicResource ControlStrokeColorDefaultBrush}" />
                </Grid>
            </Border>
            <Border x:Name="Step2" BorderThickness="0" Margin="4,0">
                <Grid>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="*" />
                        <RowDefinition Height="3" />
                    </Grid.RowDefinitions>
                    <StackPanel Grid.Row="0" Margin="8,6">
                        <TextBlock x:Name="StepText2" Text="Waiting" FontSize="11"
                                   Foreground="{DynamicResource TextFillColorTertiaryBrush}" />
                        <TextBlock Text="Quiet" FontSize="13" FontWeight="SemiBold"
                                   Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    </StackPanel>
                    <Border Grid.Row="1" Background="{DynamicResource ControlStrokeColorDefaultBrush}" />
                </Grid>
            </Border>
            <Border x:Name="Step3" BorderThickness="0" Margin="4,0">
                <Grid>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="*" />
                        <RowDefinition Height="3" />
                    </Grid.RowDefinitions>
                    <StackPanel Grid.Row="0" Margin="8,6">
                        <TextBlock x:Name="StepText3" Text="Waiting" FontSize="11"
                                   Foreground="{DynamicResource TextFillColorTertiaryBrush}" />
                        <TextBlock Text="Race watch" FontSize="13" FontWeight="SemiBold"
                                   Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    </StackPanel>
                    <Border Grid.Row="1" Background="{DynamicResource ControlStrokeColorDefaultBrush}" />
                </Grid>
            </Border>
            <Border x:Name="Step4" BorderThickness="0" Margin="4,0">
                <Grid>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="*" />
                        <RowDefinition Height="3" />
                    </Grid.RowDefinitions>
                    <StackPanel Grid.Row="0" Margin="8,6">
                        <TextBlock x:Name="StepText4" Text="Waiting" FontSize="11"
                                   Foreground="{DynamicResource TextFillColorTertiaryBrush}" />
                        <TextBlock Text="Restore" FontSize="13" FontWeight="SemiBold"
                                   Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    </StackPanel>
                    <Border Grid.Row="1" Background="{DynamicResource ControlStrokeColorDefaultBrush}" />
                </Grid>
            </Border>
            <Border x:Name="Step5" BorderThickness="0" Margin="4,0,0,0">
                <Grid>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="*" />
                        <RowDefinition Height="3" />
                    </Grid.RowDefinitions>
                    <StackPanel Grid.Row="0" Margin="8,6">
                        <TextBlock x:Name="StepText5" Text="Waiting" FontSize="11"
                                   Foreground="{DynamicResource TextFillColorTertiaryBrush}" />
                        <TextBlock Text="Copy" FontSize="13" FontWeight="SemiBold"
                                   Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    </StackPanel>
                    <Border Grid.Row="1" Background="{DynamicResource ControlStrokeColorDefaultBrush}" />
                </Grid>
            </Border>
        </UniformGrid>

        <!-- Banner -->
        <!-- RF-3. The buttons are in a row of their own, below the title and the text.
             Until 2026-10-02 they were in a third column with Width="Auto". An Auto
             column is measured with no width limit, so the WrapPanel did not wrap and
             took the width of each visible button in one line. The text column got what
             was left (22.3 of 1028, measured in tier B run 37025572541), the text
             wrapped to a column 7511.9 high, and the row of the check list got no
             height. Now the text has the full width of the banner, and the WrapPanel
             is in the "*" column, so it has a width limit and wraps. -->
        <Border x:Name="Banner" Grid.Row="2" CornerRadius="4" Padding="14,12" Margin="0,0,0,14" Visibility="Collapsed"
                Background="{DynamicResource SystemFillColorAttentionBackgroundBrush}">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="Auto" />
                    <ColumnDefinition Width="*" />
                </Grid.ColumnDefinitions>
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto" />
                    <RowDefinition Height="Auto" />
                </Grid.RowDefinitions>
                <Border Grid.Column="0" Grid.Row="0" Width="18" Height="18" CornerRadius="9" VerticalAlignment="Top"
                        Margin="0,0,10,0" Background="{DynamicResource AccentFillColorDefaultBrush}">
                    <TextBlock x:Name="BannerIcon" Text="i" FontSize="11" FontWeight="Bold"
                               HorizontalAlignment="Center" VerticalAlignment="Center"
                               Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                </Border>
                <StackPanel Grid.Column="1" Grid.Row="0">
                    <!-- One line, no wrapping (Cowork verdict on 0f0fd40, answer 6). -->
                    <TextBlock x:Name="BannerTitle" FontSize="14" FontWeight="SemiBold"
                               Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    <!-- A maximum height, so that no text of any length can take the row of
                         the check list to nothing again. A text that is higher gets a
                         scroll bar, and the build run is red for that on the first screen. -->
                    <ScrollViewer x:Name="BannerTextScroll" MaxHeight="96" VerticalScrollBarVisibility="Auto"
                                  HorizontalScrollBarVisibility="Disabled">
                        <TextBlock x:Name="BannerText" FontSize="12" TextWrapping="Wrap"
                                   Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    </ScrollViewer>
                </StackPanel>
                <!-- Each button has a top and a bottom margin of 3, so two lines of buttons
                     do not touch (the rig has 9 buttons with a GPU steering failure, and
                     they wrap). The panel takes the 3 off at its top and its bottom, so a
                     banner with one line of buttons has the height of before. -->
                <WrapPanel Grid.Column="1" Grid.Row="1" Margin="-4,7,0,-3" HorizontalAlignment="Left" Visibility="Collapsed">
                    <!-- Order: primary first, then secondary, then the two that are
                         always last (Dry run, Open log). One accent per mode is set at
                         run time by Show-ButtonSet, so no accent style is set here.
                         ContentTemplate marks the ones that raise a UAC prompt. -->
                    <Button x:Name="BtnStart" Content="Quiet and start iRacing" Margin="4,3"
                            ContentTemplate="{StaticResource ShieldContentTemplate}" />
                    <Button x:Name="BtnStartTools" Content="Quiet and start iRacing + capture tools" Margin="4,3"
                            ContentTemplate="{StaticResource ShieldContentTemplate}" />
                    <Button x:Name="BtnStartAnyway" Content="Start anyway" Margin="4,3"
                            ContentTemplate="{StaticResource ShieldContentTemplate}" />
                    <Button x:Name="BtnStartAnywayTools" Content="Start anyway with capture tools" Margin="4,3"
                            ContentTemplate="{StaticResource ShieldContentTemplate}" />
                    <Button x:Name="BtnFixGpu" Content="Fix GPU steering" Margin="4,3"
                            ContentTemplate="{StaticResource ShieldContentTemplate}" />
                    <Button x:Name="BtnRecheck" Content="Re-check" Margin="4,3" />
                    <Button x:Name="BtnEndSession" Content="End session" Margin="4,3"
                            ContentTemplate="{StaticResource ShieldContentTemplate}" />
                    <Button x:Name="BtnPush" Content="Push" Margin="4,3" />
                    <Button x:Name="BtnRestore" Content="Restore" Margin="4,3"
                            ContentTemplate="{StaticResource ShieldContentTemplate}" />
                    <Button x:Name="BtnFix" Content="Fix" Margin="4,3"
                            ContentTemplate="{StaticResource ShieldContentTemplate}" />
                    <Button x:Name="BtnRaceAnyway" Content="Race anyway" Margin="4,3"
                            ContentTemplate="{StaticResource ShieldContentTemplate}" />
                    <Button x:Name="BtnQuietAgain" Content="Quiet again" Margin="4,3"
                            ContentTemplate="{StaticResource ShieldContentTemplate}" />
                    <Button x:Name="BtnApplyTuning" Content="Apply tuning" Margin="4,3"
                            AutomationProperties.Name="Apply tuning"
                            ContentTemplate="{StaticResource ShieldContentTemplate}" />
                    <Button x:Name="BtnUndoTuning" Content="Undo tuning" Margin="4,3"
                            AutomationProperties.Name="Undo tuning"
                            ContentTemplate="{StaticResource ShieldContentTemplate}" />
                    <Button x:Name="BtnSaveLatencyMon" Content="Save LatencyMon report from clipboard" Margin="4,3" />
                    <Button x:Name="BtnOpenFolder" Content="Open folder" Margin="4,3" />
                    <Button x:Name="BtnOpenReport" Content="Open report" Margin="4,3" />
                    <Button x:Name="BtnUndo" Content="Undo every change this app made" Margin="4,3"
                            ContentTemplate="{StaticResource ShieldContentTemplate}" />
                    <Button x:Name="BtnDryRun" Content="Dry run" Margin="4,3" />
                    <Button x:Name="BtnOpenLog" Content="Open log" Margin="4,3" />
                </WrapPanel>
            </Grid>
        </Border>

        <!-- Stage (design C): the ring, the title, the one line, the note, the one main button, the links, the options -->
        <Grid Grid.Row="3">
            <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                <StackPanel x:Name="MainStage" HorizontalAlignment="Center" VerticalAlignment="Center" MaxWidth="760" Margin="0,6">
                    <Grid Width="168" Height="168" HorizontalAlignment="Center" Margin="0,0,0,14">
                        <Ellipse Width="152" Height="152" StrokeThickness="10"
                                 Stroke="{DynamicResource ControlStrokeColorDefaultBrush}" />
                        <Ellipse x:Name="RingArc" Width="152" Height="152" StrokeThickness="10"
                                 StrokeDashCap="Round" RenderTransformOrigin="0.5,0.5"
                                 Stroke="{DynamicResource SystemFillColorSuccessBrush}">
                            <Ellipse.RenderTransform>
                                <RotateTransform Angle="-90" />
                            </Ellipse.RenderTransform>
                        </Ellipse>
                        <TextBlock x:Name="TxtRingCenter" FontSize="64" FontWeight="Bold"
                                   HorizontalAlignment="Center" VerticalAlignment="Center"
                                   Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    </Grid>
                    <TextBlock x:Name="TxtMainTitle" FontSize="40" FontWeight="Bold" TextAlignment="Center"
                               TextWrapping="Wrap" HorizontalAlignment="Center" Margin="0,0,0,8"
                               Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    <TextBlock x:Name="TxtMainLine" FontSize="17" TextAlignment="Center" TextWrapping="Wrap"
                               MaxWidth="620" HorizontalAlignment="Center" Margin="0,0,0,14"
                               Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    <Border x:Name="NoteBox" Visibility="Collapsed" CornerRadius="10" Padding="20,12" MaxWidth="620"
                            Margin="0,0,0,14" HorizontalAlignment="Center" BorderThickness="1"
                            BorderBrush="{DynamicResource ControlStrokeColorDefaultBrush}"
                            Background="{DynamicResource CardBackgroundFillColorDefaultBrush}">
                        <StackPanel HorizontalAlignment="Center">
                            <TextBlock x:Name="TxtNote" FontSize="15" TextWrapping="Wrap" TextAlignment="Center"
                                       Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                            <Button x:Name="BtnNoteDetails" Style="{StaticResource LinkButtonStyle}"
                                    HorizontalAlignment="Center" Margin="0,4,0,0" />
                        </StackPanel>
                    </Border>
                    <Button x:Name="BtnMain" Style="{StaticResource MainButtonStyle}" Height="60" MinWidth="380"
                            FontSize="18" FontWeight="SemiBold" HorizontalAlignment="Center" Margin="0,6,0,12"
                            Padding="32,0" />
                    <StackPanel x:Name="LinkRow" Orientation="Horizontal" HorizontalAlignment="Center" Margin="0,0,0,12">
                        <Button x:Name="BtnLink1" Style="{StaticResource LinkButtonStyle}" Margin="12,0" />
                        <Button x:Name="BtnLink2" Style="{StaticResource LinkButtonStyle}" Margin="12,0" />
                    </StackPanel>
                    <StackPanel x:Name="OptionsPanel" HorizontalAlignment="Center">
                        <TextBlock x:Name="TxtHint" FontSize="14" TextAlignment="Center" Margin="0,0,0,8"
                                   Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                        <StackPanel Orientation="Horizontal" HorizontalAlignment="Center">
                            <CheckBox x:Name="ChkTools" Margin="12,0" />
                            <CheckBox x:Name="ChkTrace" Margin="12,0" />
                        </StackPanel>
                    </StackPanel>
                </StackPanel>
            </ScrollViewer>
        </Grid>

        <!-- Status bar (design C): the four steps on the left, the Windows state and three short items on the right -->
        <Border x:Name="StatusBar" Grid.Row="4" Margin="0,10,0,0" Padding="14,0" Height="44" CornerRadius="6" BorderThickness="1"
                BorderBrush="{DynamicResource ControlStrokeColorDefaultBrush}"
                Background="{DynamicResource CardBackgroundFillColorDefaultBrush}">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="Auto" />
                    <ColumnDefinition Width="*" />
                </Grid.ColumnDefinitions>
                <StackPanel Grid.Column="0" Orientation="Horizontal" VerticalAlignment="Center">
                    <TextBlock x:Name="BarStep0" FontSize="13" Margin="0,0,18,0" />
                    <TextBlock x:Name="BarStep1" FontSize="13" Margin="0,0,18,0" />
                    <TextBlock x:Name="BarStep2" FontSize="13" Margin="0,0,18,0" />
                    <TextBlock x:Name="BarStep3" FontSize="13" Margin="0,0,18,0" />
                </StackPanel>
                <StackPanel Grid.Column="1" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
                    <Button x:Name="BtnBarPill" Style="{StaticResource PillButtonStyle}">
                        <StackPanel Orientation="Horizontal">
                            <Ellipse x:Name="BarDot" Width="8" Height="8" Margin="0,0,6,0" VerticalAlignment="Center"
                                     Fill="{DynamicResource SystemFillColorSuccessBrush}" />
                            <TextBlock x:Name="BarPillText" FontSize="13" VerticalAlignment="Center" />
                        </StackPanel>
                    </Button>
                    <TextBlock x:Name="BarItem1" FontSize="13" Margin="18,0,0,0" VerticalAlignment="Center"
                               Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    <TextBlock x:Name="BarItem2" FontSize="13" Margin="18,0,0,0" VerticalAlignment="Center"
                               Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    <TextBlock x:Name="BarItem3" FontSize="13" Margin="18,0,0,0" VerticalAlignment="Center"
                               Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                </StackPanel>
            </Grid>
        </Border>
        <!-- The old status line stays in the tree, and is not shown: Show-StatusLine still writes to it. -->
        <Grid Grid.Row="4" Visibility="Collapsed">
            <TextBlock x:Name="TxtStatusLeft" FontSize="12" />
            <TextBlock x:Name="TxtStatusRight" FontSize="12" HorizontalAlignment="Right" />
        </Grid>

    </Grid>

        <!-- Details (design C): the check list, the session list and the timeline, opened by Show details or More -->
        <Border x:Name="DetailsOverlay" Visibility="Collapsed" Panel.ZIndex="10" HorizontalAlignment="Stretch" VerticalAlignment="Stretch"
                Padding="24,12,24,22" Background="{DynamicResource SolidBackgroundFillColorBaseBrush}">
            <Grid>
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto" />
                    <RowDefinition Height="*" />
                </Grid.RowDefinitions>
                <Grid Grid.Row="0" Margin="0,0,0,12">
                    <TextBlock x:Name="TxtDetailsTitle" FontSize="22" FontWeight="SemiBold" VerticalAlignment="Center"
                               Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    <Button x:Name="BtnDetailsAll" Style="{StaticResource LinkButtonStyle}" HorizontalAlignment="Right" Margin="0,0,96,0" />
                    <Button x:Name="BtnDetailsClose" HorizontalAlignment="Right" />
                </Grid>
        <Grid Grid.Row="1">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="1.4*" />
                <ColumnDefinition Width="12" />
                <ColumnDefinition Width="1*" />
            </Grid.ColumnDefinitions>

            <ScrollViewer Grid.Column="0" VerticalScrollBarVisibility="Auto">
                <StackPanel>
                    <TextBlock x:Name="ListLeftTitle" Text="Checks" FontSize="14" FontWeight="SemiBold"
                               Margin="0,0,0,8" Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    <ItemsControl x:Name="CheckList" ItemTemplate="{StaticResource CheckRowTemplate}" />
                </StackPanel>
            </ScrollViewer>

            <Border Grid.Column="2" Style="{StaticResource CardBorderStyle}" Padding="16" Margin="0"
                    VerticalAlignment="Stretch">
                <ScrollViewer VerticalScrollBarVisibility="Auto">
                    <StackPanel>
                        <TextBlock x:Name="ListRightTitle" Text="This session" FontSize="14" FontWeight="SemiBold"
                                   Margin="0,0,0,10" Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                        <ItemsControl x:Name="SideKeys" ItemTemplate="{StaticResource SideKeyRowTemplate}"
                                      Margin="0,0,0,10" />
                        <ItemsControl x:Name="Timeline" ItemTemplate="{StaticResource TimelineRowTemplate}" />
                        <TextBlock x:Name="TxtVerdict" FontSize="14" FontWeight="SemiBold" TextWrapping="Wrap"
                                   Margin="0,10,0,0"
                                   Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    </StackPanel>
                </ScrollViewer>
            </Border>
        </Grid>
            </Grid>
        </Border>

        <!-- What SimRig changes (design C): a panel that comes in from the right over a dim background -->
        <Grid x:Name="PanelOverlay" Visibility="Collapsed" Panel.ZIndex="11" HorizontalAlignment="Stretch" VerticalAlignment="Stretch">
            <Border Background="{DynamicResource TextFillColorPrimaryBrush}" Opacity="0.28" />
            <Border HorizontalAlignment="Right" Width="460" Padding="26,24" BorderThickness="1,0,0,0"
                    BorderBrush="{DynamicResource ControlStrokeColorDefaultBrush}"
                    Background="{DynamicResource SolidBackgroundFillColorBaseBrush}">
                <Grid>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="Auto" />
                        <RowDefinition Height="*" />
                        <RowDefinition Height="Auto" />
                    </Grid.RowDefinitions>
                    <Grid Grid.Row="0" Margin="0,0,0,14">
                        <Grid.ColumnDefinitions>
                            <ColumnDefinition Width="*" />
                            <ColumnDefinition Width="Auto" />
                        </Grid.ColumnDefinitions>
                        <StackPanel Grid.Column="0">
                            <TextBlock x:Name="TxtPanelTitle" FontSize="20" FontWeight="Bold"
                                       Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                            <TextBlock x:Name="TxtPanelIntro" FontSize="14" TextWrapping="Wrap" Margin="0,4,0,0"
                                       Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                        </StackPanel>
                        <Button x:Name="BtnPanelClose" Grid.Column="1" VerticalAlignment="Top" Margin="12,0,0,0" />
                    </Grid>
                    <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                        <StackPanel x:Name="PanelGroups" />
                    </ScrollViewer>
                    <Grid Grid.Row="2" Margin="0,12,0,0">
                        <Grid.ColumnDefinitions>
                            <ColumnDefinition Width="Auto" />
                            <ColumnDefinition Width="*" />
                        </Grid.ColumnDefinitions>
                        <Button x:Name="BtnPanelShowAll" Grid.Column="0" Style="{StaticResource LinkButtonStyle}" />
                        <TextBlock x:Name="TxtPanelFoot" Grid.Column="1" FontSize="13" TextAlignment="Right" VerticalAlignment="Center"
                                   Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    </Grid>
                </Grid>
            </Border>
        </Grid>

        <!-- Apply tuning: second confirmation (flag 7) -->
        <Border x:Name="TuningConfirmDialog" Visibility="Collapsed" Panel.ZIndex="12"
                HorizontalAlignment="Stretch" VerticalAlignment="Stretch">
            <Border Style="{StaticResource CardBorderStyle}" MaxWidth="480"
                    HorizontalAlignment="Center" VerticalAlignment="Center" Padding="20">
                <StackPanel>
                    <TextBlock x:Name="TuningConfirmTitle" FontSize="16" FontWeight="SemiBold"
                               Text="Confirm tuning changes"
                               Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    <TextBlock x:Name="TuningConfirmText" FontSize="13" TextWrapping="Wrap" Margin="0,10,0,0"
                               Text="Confirm the changes."
                               Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    <StackPanel x:Name="TuningTickList" Visibility="Collapsed" Margin="0,4,0,0" />
                    <WrapPanel HorizontalAlignment="Right" Margin="0,16,0,0">
                        <Button x:Name="BtnTuningConfirmCancel" Content="Cancel" Margin="4,0"
                                AutomationProperties.Name="Cancel tuning changes" />
                        <Button x:Name="BtnTuningConfirmApply" Content="Apply" Margin="4,0"
                                ContentTemplate="{StaticResource ShieldContentTemplate}"
                                AutomationProperties.Name="Apply tuning changes"
                                Style="{DynamicResource AccentButtonStyle}" />
                    </WrapPanel>
                </StackPanel>
            </Border>
        </Border>

        <!-- v4.2 screens: First run, My PC, Gaps, Score, Share, About -->
        <Grid x:Name="ScreenFirstRun" Visibility="Collapsed" Background="{DynamicResource SolidBackgroundFillColorBaseBrush}" Margin="24,4,24,76">
            <Border Style="{StaticResource CardBorderStyle}" MaxWidth="640"
                    HorizontalAlignment="Center" VerticalAlignment="Center" Padding="20">
                <StackPanel>
                    <TextBlock x:Name="TxtFirstRunTitle" FontSize="18" FontWeight="SemiBold"
                               Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    <TextBlock x:Name="TxtFirstRunChangesHeading" FontSize="13" FontWeight="SemiBold"
                               Margin="0,14,0,0" Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    <TextBlock x:Name="TxtFirstRunChangesBody" FontSize="12" TextWrapping="Wrap"
                               Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    <TextBlock x:Name="TxtFirstRunNeverHeading" FontSize="13" FontWeight="SemiBold"
                               Margin="0,14,0,0" Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    <TextBlock x:Name="TxtFirstRunNeverBody" FontSize="12" TextWrapping="Wrap"
                               Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    <TextBlock x:Name="TxtFirstRunSessionLabel" FontSize="12" Margin="0,14,0,0"
                               Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    <TextBlock x:Name="TxtFirstRunSessionPath" FontSize="12" Style="{StaticResource MonoTextStyle}" />
                    <TextBlock x:Name="TxtFirstRunFolderNote" FontSize="12" TextWrapping="Wrap" Margin="0,6,0,0" Visibility="Collapsed"
                               Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    <WrapPanel Margin="0,16,0,0">
                        <Button x:Name="BtnFirstRunChangeFolder" Margin="0,0,8,0" />
                        <Button x:Name="BtnFirstRunDryRun" Margin="0,0,8,0" />
                        <Button x:Name="BtnFirstRunGuide" Margin="0,0,8,0" />
                        <Button x:Name="BtnFirstRunContinue" Margin="0,0,8,0" Style="{DynamicResource AccentButtonStyle}" />
                    </WrapPanel>
                </StackPanel>
            </Border>
        </Grid>

        <Grid x:Name="ScreenMyPc" Visibility="Collapsed" Background="{DynamicResource SolidBackgroundFillColorBaseBrush}" Margin="24,4,24,76">
            <Button x:Name="BtnBackMyPc" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,12,16,0" Panel.ZIndex="5" />
            <ScrollViewer VerticalScrollBarVisibility="Auto">
                <StackPanel Margin="16">
                    <TextBlock x:Name="TxtMyPcTitle" FontSize="18" FontWeight="SemiBold"
                               Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    <TextBlock x:Name="TxtMyPcCpuTitle" FontSize="13" FontWeight="SemiBold" Margin="0,12,0,4"
                               Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    <ItemsControl x:Name="MyPcCpuCard" ItemTemplate="{StaticResource CheckRowTemplate}" />
                    <TextBlock x:Name="TxtMyPcGpuTitle" FontSize="13" FontWeight="SemiBold" Margin="0,12,0,4"
                               Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    <ItemsControl x:Name="MyPcGpuCard" ItemTemplate="{StaticResource CheckRowTemplate}" />
                    <TextBlock x:Name="TxtMyPcDisplayTitle" FontSize="13" FontWeight="SemiBold" Margin="0,12,0,4"
                               Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    <ItemsControl x:Name="MyPcDisplayCard" ItemTemplate="{StaticResource CheckRowTemplate}" />
                    <Button x:Name="BtnConfirmDisplayLayout" HorizontalAlignment="Left" Margin="0,4,0,0" />
                    <TextBlock x:Name="TxtMyPcIracingTitle" FontSize="13" FontWeight="SemiBold" Margin="0,12,0,4"
                               Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    <ItemsControl x:Name="MyPcIracingCard" ItemTemplate="{StaticResource CheckRowTemplate}" />
                    <TextBlock x:Name="TxtMyPcPeripheralsTitle" FontSize="13" FontWeight="SemiBold" Margin="0,12,0,4"
                               Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    <ItemsControl x:Name="MyPcPeripheralsCard" ItemTemplate="{StaticResource CheckRowTemplate}" />
                    <TextBlock x:Name="TxtMyPcToolsTitle" FontSize="13" FontWeight="SemiBold" Margin="0,12,0,4"
                               Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    <ItemsControl x:Name="ToolsList" ItemTemplate="{StaticResource ToolRowTemplate}" />
                    <Border x:Name="MyPcSessionSizeWarn" Style="{StaticResource CardBorderStyle}"
                            Visibility="Collapsed" Margin="0,12,0,0">
                        <StackPanel Orientation="Horizontal">
                            <TextBlock x:Name="TxtMyPcSessionSizeWarn" FontSize="12" VerticalAlignment="Center"
                                       Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                            <Button x:Name="BtnOpenSessionFolder" Margin="12,0,0,0" />
                        </StackPanel>
                    </Border>
                    <!-- The hard-fault trace. Its own card because it is the one
                         thing here that runs FOR a whole stint rather than once:
                         start it before you drive, stop it when you are done. -->
                    <Border Style="{StaticResource CardBorderStyle}" Margin="0,12,0,0">
                        <StackPanel>
                            <TextBlock x:Name="TxtHardFaultTraceTitle" FontWeight="SemiBold"
                                       Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                            <TextBlock x:Name="TxtHardFaultTraceState" FontSize="12" TextWrapping="Wrap" Margin="0,4,0,8"
                                       Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                            <Button x:Name="BtnHardFaultTrace" HorizontalAlignment="Left"
                                    ContentTemplate="{StaticResource ShieldContentTemplate}" />
                        </StackPanel>
                    </Border>
                </StackPanel>
            </ScrollViewer>
        </Grid>

        <Grid x:Name="ScreenGaps" Visibility="Collapsed" Background="{DynamicResource SolidBackgroundFillColorBaseBrush}" Margin="24,4,24,76">
            <Button x:Name="BtnBackGaps" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,12,16,0" Panel.ZIndex="5" />
            <DockPanel Margin="16">
                <TextBlock x:Name="TxtGapsTitle" DockPanel.Dock="Top" FontSize="18" FontWeight="SemiBold"
                           Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="0,10,0,10">
                    <TextBlock x:Name="TxtGapsFilterLabel" VerticalAlignment="Center" Margin="0,0,8,0"
                               Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    <ComboBox x:Name="GapsFilterSeverity" Width="160" />
                    <Button x:Name="BtnExportGaps" Margin="16,0,0,0" />
                </StackPanel>
                <ItemsControl x:Name="GapsList" ItemTemplate="{StaticResource CheckRowTemplate}" />
            </DockPanel>
        </Grid>

        <Grid x:Name="ScreenScore" Visibility="Collapsed" Background="{DynamicResource SolidBackgroundFillColorBaseBrush}" Margin="24,4,24,76">
            <Button x:Name="BtnBackScore" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,12,16,0" Panel.ZIndex="5" />
            <StackPanel Margin="16">
                <TextBlock x:Name="TxtScoreTitle" FontSize="18" FontWeight="SemiBold"
                           Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                <Grid Margin="0,12,0,0">
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*" />
                        <ColumnDefinition Width="*" />
                    </Grid.ColumnDefinitions>
                    <StackPanel Grid.Column="0" Margin="0,0,8,0">
                        <TextBlock x:Name="TxtScoreBeforeTitle" FontSize="13" FontWeight="SemiBold"
                                   Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                        <ItemsControl x:Name="ScoreBeforeCard" ItemTemplate="{StaticResource CheckRowTemplate}" />
                        <Button x:Name="BtnCaptureBefore" Visibility="Collapsed" Margin="0,8,0,0" HorizontalAlignment="Left" />
                    </StackPanel>
                    <StackPanel Grid.Column="1" Margin="8,0,0,0">
                        <TextBlock x:Name="TxtScoreAfterTitle" FontSize="13" FontWeight="SemiBold"
                                   Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                        <ItemsControl x:Name="ScoreAfterCard" ItemTemplate="{StaticResource CheckRowTemplate}" />
                        <Button x:Name="BtnCaptureAfter" Visibility="Collapsed" Margin="0,8,0,0" HorizontalAlignment="Left" />
                    </StackPanel>
                </Grid>
                <TextBlock x:Name="TxtScoreLimits" FontSize="11" TextWrapping="Wrap" Margin="0,14,0,0"
                           Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
            </StackPanel>
        </Grid>

        <Grid x:Name="ScreenShare" Visibility="Collapsed" Background="{DynamicResource SolidBackgroundFillColorBaseBrush}" Margin="24,4,24,76">
            <Button x:Name="BtnBackShare" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,12,16,0" Panel.ZIndex="5" />
            <StackPanel Margin="16">
                <TextBlock x:Name="TxtShareTitle" FontSize="18" FontWeight="SemiBold"
                           Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                <TextBlock x:Name="TxtShareWhy" FontSize="12" TextWrapping="Wrap" Margin="0,6,0,0"
                           Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                <TextBlock x:Name="TxtSharePreviewLabel" FontSize="12" FontWeight="SemiBold" Margin="0,14,0,4"
                           Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                <Border Style="{StaticResource CardBorderStyle}" MaxHeight="240">
                    <ScrollViewer VerticalScrollBarVisibility="Auto">
                        <TextBlock x:Name="TxtSharePreview" Style="{StaticResource MonoTextStyle}" TextWrapping="Wrap" />
                    </ScrollViewer>
                </Border>
                <WrapPanel Margin="0,14,0,0">
                    <Button x:Name="BtnSaveReport" Margin="0,0,8,0" />
                    <Button x:Name="BtnOpenIssueForm" Margin="0,0,8,0" />
                    <Button x:Name="BtnDisableShare" Visibility="Collapsed" Margin="0,0,8,0" />
                </WrapPanel>
            </StackPanel>
        </Grid>

        <Grid x:Name="ScreenAbout" Visibility="Collapsed" Background="{DynamicResource SolidBackgroundFillColorBaseBrush}" Margin="24,4,24,76">
            <Button x:Name="BtnBackAbout" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,12,16,0" Panel.ZIndex="5" />
            <StackPanel Margin="16" MaxWidth="480">
                <StackPanel Orientation="Horizontal">
                    <!-- Source is set in code, from the installed simrig.ico. A path
                         in the XAML would be relative to the process working folder,
                         which is not the install folder when a shortcut sets one. -->
                    <Image x:Name="AboutIcon" Width="40" Height="40" Margin="0,0,12,0"
                           VerticalAlignment="Center" RenderOptions.BitmapScalingMode="HighQuality" />
                    <TextBlock x:Name="TxtAboutTitle" FontSize="18" FontWeight="SemiBold"
                               VerticalAlignment="Center"
                               Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                </StackPanel>
                <StackPanel Orientation="Horizontal" Margin="0,12,0,0">
                    <TextBlock x:Name="TxtAboutVersionLabel" Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    <TextBlock x:Name="TxtAboutVersion" Margin="6,0,0,0" Style="{StaticResource MonoTextStyle}" />
                </StackPanel>
                <StackPanel Orientation="Horizontal" Margin="0,4,0,0">
                    <TextBlock x:Name="TxtAboutCommitLabel" Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    <TextBlock x:Name="TxtAboutCommit" Margin="6,0,0,0" Style="{StaticResource MonoTextStyle}" />
                </StackPanel>
                <StackPanel Orientation="Horizontal" Margin="0,4,0,0">
                    <TextBlock x:Name="TxtAboutHashLabel" Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    <TextBlock x:Name="TxtAboutHash" Margin="6,0,0,0" Style="{StaticResource MonoTextStyle}" />
                </StackPanel>
                <TextBlock x:Name="TxtAboutUpdateStatus" FontSize="12" Margin="0,10,0,0"
                           Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                <TextBlock x:Name="TxtAboutCredits" FontSize="12" Margin="0,10,0,0"
                           Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                <WrapPanel Margin="0,14,0,0">
                    <Button x:Name="BtnCheckUpdate" Margin="0,0,8,0" />
                    <Button x:Name="BtnBuyMeACoffee" Visibility="Collapsed" Margin="0,0,8,0" />
                    <Button x:Name="BtnUninstall" Margin="0,0,8,0" />
                </WrapPanel>
            </StackPanel>
        </Grid>

        <Border x:Name="UninstallDialog" Visibility="Collapsed" Panel.ZIndex="12"
                HorizontalAlignment="Stretch" VerticalAlignment="Stretch">
            <Border Style="{StaticResource CardBorderStyle}" MaxWidth="480"
                    HorizontalAlignment="Center" VerticalAlignment="Center" Padding="20">
                <StackPanel>
                    <TextBlock x:Name="TxtUninstallTitle" FontSize="16" FontWeight="SemiBold"
                               Foreground="{DynamicResource TextFillColorPrimaryBrush}" />
                    <TextBlock x:Name="TxtUninstallText" FontSize="13" TextWrapping="Wrap" Margin="0,10,0,0"
                               Foreground="{DynamicResource TextFillColorSecondaryBrush}" />
                    <WrapPanel HorizontalAlignment="Right" Margin="0,16,0,0">
                        <Button x:Name="BtnUninstallCancel" Margin="4,0" />
                        <Button x:Name="BtnUninstallConfirm" Margin="4,0" Style="{DynamicResource AccentButtonStyle}"
                                ContentTemplate="{StaticResource ShieldContentTemplate}" />
                    </WrapPanel>
                </StackPanel>
            </Border>
        </Border>
    </Grid>
</Window>
'@

# ---------------------------------------------------------------------------
# Button mode map (exposed for tests)
# ---------------------------------------------------------------------------

$script:ButtonModeMap = @{
    # The tuning buttons are in the three preflight modes only. They used to be
    # outside this map entirely, which meant they stayed visible in every mode -
    # the rig photos show Apply tuning, the brightest button on the screen, beside
    # End session while driving. The click was refused by the guards, so it was a
    # dead click on the loudest control (beta.1 review, section 7).
    Preflight   = @('BtnStart', 'BtnStartTools', 'BtnRecheck', 'BtnApplyTuning', 'BtnUndoTuning', 'BtnUndo', 'BtnDryRun', 'BtnOpenLog')
    NotReady    = @('BtnStartAnyway', 'BtnStartAnywayTools', 'BtnRecheck', 'BtnApplyTuning', 'BtnUndoTuning', 'BtnUndo', 'BtnDryRun', 'BtnOpenLog')
    NotReadyGpu = @('BtnFixGpu', 'BtnStartAnyway', 'BtnStartAnywayTools', 'BtnRecheck', 'BtnApplyTuning', 'BtnUndoTuning', 'BtnUndo', 'BtnDryRun', 'BtnOpenLog')
    Busy        = @()
    Watching    = @('BtnEndSession', 'BtnOpenLog')
    # BtnRecheck: a finished session ends with a way to the next one (re-check, then Start). Before
    # 2026-11-08 the only way on from here was to close the console and open it again.
    Restored    = @('BtnPush', 'BtnSaveLatencyMon', 'BtnOpenFolder', 'BtnOpenReport', 'BtnRecheck', 'BtnOpenLog')
    # BtnRaceAnyway: an unfinished or partly restored session must never be a dead end (2026-11-08).
    RestoredRed = @('BtnFix', 'BtnRestore', 'BtnRaceAnyway', 'BtnUndo', 'BtnOpenLog')
    Pushed      = @('BtnSaveLatencyMon', 'BtnOpenFolder', 'BtnOpenReport', 'BtnOpenLog')
    # After a restore that the 45 minute menu timeout started, when the sim starts again: one click quiets Windows
    # again for a new session (2026-11-08).
    QuietAgain  = @('BtnQuietAgain', 'BtnPush', 'BtnOpenReport', 'BtnOpenLog')
}

# One accent per mode: the button that is the thing to do next in that state.
# Fluent 2 allows one accent per surface, and the preflight strip had three at
# once (Start, Re-check, Apply tuning), which is the same as none - the eye has
# nothing to pick. Set at run time rather than in the XAML, because the same
# button is the answer in one mode and a secondary choice in another: Re-check is
# the accent in NotReady and a plain button in Preflight.
#
# A mode may have no accent. Busy shows no buttons at all.
$script:ButtonModeAccentMap = @{
    Preflight   = 'BtnStart'
    NotReady    = 'BtnRecheck'
    NotReadyGpu = 'BtnFixGpu'
    Busy        = ''
    Watching    = 'BtnEndSession'
    Restored    = 'BtnPush'
    RestoredRed = 'BtnFix'
    Pushed      = 'BtnOpenReport'
    QuietAgain  = 'BtnQuietAgain'
}

# All buttons that Show-ButtonSet knows about (union of every mode's list).
$script:AllButtonNames = @(
    'BtnDryRun', 'BtnStart', 'BtnStartTools', 'BtnStartAnyway', 'BtnStartAnywayTools', 'BtnFixGpu', 'BtnRecheck', 'BtnEndSession',
    'BtnRestore', 'BtnFix', 'BtnRaceAnyway', 'BtnQuietAgain', 'BtnUndo', 'BtnPush', 'BtnSaveLatencyMon',
    'BtnOpenFolder', 'BtnOpenReport', 'BtnOpenLog',
    'BtnApplyTuning', 'BtnUndoTuning'
)

# v4.2 screens (exposed for tests) and every named element they add.
$script:ScreenNames = @('ScreenFirstRun', 'ScreenMyPc', 'ScreenGaps', 'ScreenScore', 'ScreenShare', 'ScreenAbout')

# Design C (beta.2 P5): the elements of the main screen, the status bar and the details overlay.
$script:MainScreenNames = @(
    'MainStage', 'RingArc', 'TxtRingCenter', 'TxtMainTitle', 'TxtMainLine', 'NoteBox', 'TxtNote', 'BtnNoteDetails',
    'BtnMain', 'LinkRow', 'BtnLink1', 'BtnLink2', 'OptionsPanel', 'TxtHint', 'ChkTools', 'ChkTrace', 'BtnMore',
    'StatusBar', 'BarStep0', 'BarStep1', 'BarStep2', 'BarStep3', 'BtnBarPill', 'BarDot', 'BarPillText', 'BarItem1', 'BarItem2', 'BarItem3',
    'DetailsOverlay', 'TxtDetailsTitle', 'BtnDetailsClose', 'BtnDetailsAll',
    'PanelOverlay', 'TxtPanelTitle', 'TxtPanelIntro', 'BtnPanelClose', 'PanelGroups', 'BtnPanelShowAll', 'TxtPanelFoot'
)

$script:V42ContractNames = @(
    'ScreenFirstRun', 'ScreenMyPc', 'ScreenGaps', 'ScreenScore', 'ScreenShare', 'ScreenAbout',
    'TxtFirstRunTitle', 'TxtFirstRunChangesHeading', 'TxtFirstRunChangesBody',
    'TxtFirstRunNeverHeading', 'TxtFirstRunNeverBody', 'TxtFirstRunSessionLabel', 'TxtFirstRunSessionPath',
    'BtnFirstRunChangeFolder', 'BtnFirstRunDryRun', 'BtnFirstRunGuide', 'BtnFirstRunContinue', 'TxtFirstRunFolderNote',
    'BtnBackMyPc', 'BtnBackGaps', 'BtnBackScore', 'BtnBackShare', 'BtnBackAbout',
    'TxtMyPcTitle', 'TxtMyPcCpuTitle', 'MyPcCpuCard', 'TxtMyPcGpuTitle', 'MyPcGpuCard',
    'TxtMyPcDisplayTitle', 'MyPcDisplayCard', 'BtnConfirmDisplayLayout',
    'TxtMyPcIracingTitle', 'MyPcIracingCard', 'TxtMyPcPeripheralsTitle', 'MyPcPeripheralsCard',
    'TxtMyPcToolsTitle', 'ToolsList', 'MyPcSessionSizeWarn', 'TxtMyPcSessionSizeWarn', 'BtnOpenSessionFolder',
    'TxtHardFaultTraceTitle', 'TxtHardFaultTraceState', 'BtnHardFaultTrace',
    'TxtGapsTitle', 'TxtGapsFilterLabel', 'GapsFilterSeverity', 'BtnExportGaps', 'GapsList',
    'TxtScoreTitle', 'TxtScoreBeforeTitle', 'ScoreBeforeCard', 'BtnCaptureBefore',
    'TxtScoreAfterTitle', 'ScoreAfterCard', 'BtnCaptureAfter', 'TxtScoreLimits',
    'TxtShareTitle', 'TxtShareWhy', 'TxtSharePreviewLabel', 'TxtSharePreview',
    'BtnSaveReport', 'BtnOpenIssueForm', 'BtnDisableShare',
    'TxtAboutTitle', 'TxtAboutVersionLabel', 'TxtAboutVersion', 'TxtAboutCommitLabel', 'TxtAboutCommit',
    'TxtAboutHashLabel', 'TxtAboutHash', 'TxtAboutUpdateStatus', 'TxtAboutCredits',
    'BtnCheckUpdate', 'BtnBuyMeACoffee', 'BtnUninstall',
    'UninstallDialog', 'TxtUninstallTitle', 'TxtUninstallText', 'BtnUninstallCancel', 'BtnUninstallConfirm'
)

# Static text keys (requirement G-19): every element above whose text never
# changes at runtime maps to a key in SimRig.Strings.ps1. Dynamic values
# (row content, About's Version/Commit/Hash, the Share preview JSON) are
# set by their own Show-* functions from controller-supplied values, not
# from this map.
$script:V42StaticTextMap = @{
    # A TextBlock: its label goes through .Text. Putting it in the button map
    # instead set .Content on a TextBlock, which throws - and the console would
    # have thrown at startup on Windows, where Initialize-ScreenText runs for
    # real. Found by the screenshot render on the first Windows run.
    TxtHardFaultTraceTitle    = 'MyPc_HardFaultTitle'
    TxtFirstRunTitle          = 'FirstRun_Title'
    TxtFirstRunChangesHeading = 'FirstRun_ChangesHeading'
    TxtFirstRunChangesBody    = 'FirstRun_ChangesBody'
    TxtFirstRunNeverHeading   = 'FirstRun_NeverHeading'
    TxtFirstRunNeverBody      = 'FirstRun_NeverBody'
    TxtFirstRunSessionLabel   = 'FirstRun_SessionFolder'
    TxtMyPcTitle              = 'MyPc_Title'
    TxtMyPcCpuTitle           = 'MyPc_CpuCardTitle'
    TxtMyPcGpuTitle           = 'MyPc_GpuCardTitle'
    TxtMyPcDisplayTitle       = 'MyPc_DisplayCardTitle'
    TxtMyPcIracingTitle       = 'MyPc_IracingCardTitle'
    TxtMyPcPeripheralsTitle   = 'MyPc_PeripheralsTitle'
    TxtMyPcToolsTitle         = 'MyPc_ToolsCardTitle'
    TxtGapsTitle              = 'Gaps_Title'
    TxtGapsFilterLabel        = 'Gaps_FilterLabel'
    TxtScoreTitle             = 'Score_Title'
    TxtScoreBeforeTitle       = 'Score_BeforeTitle'
    TxtScoreAfterTitle        = 'Score_AfterTitle'
    TxtScoreLimits            = 'Score_Limits'
    TxtShareTitle             = 'Share_Title'
    TxtShareWhy               = 'Share_Why'
    TxtSharePreviewLabel      = 'Share_PreviewLabel'
    TxtAboutTitle             = 'About_Title'
    TxtAboutVersionLabel      = 'About_VersionLabel'
    TxtAboutCommitLabel       = 'About_CommitLabel'
    TxtAboutHashLabel         = 'About_HashLabel'
    TxtAboutCredits           = 'About_Credits'
    TxtUninstallTitle         = 'Uninstall_Title'
    TxtUninstallText          = 'Uninstall_Text'
}

# Buttons on the v4.2 screens: Content and AutomationProperties.Name both
# come from the same string key (G-19), set by Initialize-ScreenText.
# Non-button interactive controls on the v4.2 screens that need only an
# AutomationProperties.Name (G-19): element name -> string key.
$script:V42AutomationOnlyMap = @{
    GapsFilterSeverity = 'Gaps_FilterAutomationName'
}

$script:V42ButtonTextMap = @{
    BtnFirstRunChangeFolder = 'FirstRun_ChangeFolder'
    BtnFirstRunDryRun       = 'FirstRun_DryRun'
    BtnFirstRunGuide        = 'FirstRun_Guide'
    BtnFirstRunContinue     = 'FirstRun_Continue'
    BtnConfirmDisplayLayout = 'MyPc_ConfirmDisplayLabel'
    BtnOpenSessionFolder    = 'MyPc_OpenSessionFolder'
    BtnHardFaultTrace       = 'MyPc_HardFaultStart'
    BtnExportGaps           = 'Gaps_Export'
    BtnCaptureBefore        = 'Score_CaptureBefore'
    BtnCaptureAfter         = 'Score_CaptureAfter'
    BtnSaveReport           = 'Share_Save'
    BtnOpenIssueForm        = 'Share_OpenIssue'
    BtnDisableShare         = 'Share_Disable'
    BtnCheckUpdate          = 'About_CheckUpdate'
    BtnBuyMeACoffee         = 'About_BuyMeACoffee'
    BtnUninstallCancel      = 'Uninstall_Cancel'
    BtnUninstall            = 'Uninstall_Open'
    BtnUninstallConfirm     = 'Uninstall_Confirm'
    BtnBackMyPc             = 'Screen_Back'
    BtnBackGaps             = 'Screen_Back'
    BtnBackScore            = 'Screen_Back'
    BtnBackShare            = 'Screen_Back'
    BtnBackAbout            = 'Screen_Back'
}

# ---------------------------------------------------------------------------
# Apply tuning: row content (flag 7; CONTRACT.md view row shape)
# ---------------------------------------------------------------------------

# Fixed text for the four Apply tuning rows. Name/Detail/RestartText never
# change; the controller builds the full row (Name Detail Value Verdict,
# the same shape ConvertTo-PreflightViewRow uses) by adding Value as
# 'now -> new' from engine output, and Verdict 'Warn' when RestartNeeded
# is $true, 'Info' when it is $false (existing badge vocabulary - see
# BadgeBorderStyle above; this file adds no new Verdict values).
$script:TuningItems = @(
    [pscustomobject]@{
        Id            = 'GpuSteering'
        Name          = 'GPU interrupt steering'
        Detail        = 'Moves the graphics card interrupt to one CPU core.'
        RestartText   = 'Needs a restart. The screens go black for a few seconds.'
        RestartNeeded = $true
    }
    [pscustomobject]@{
        Id            = 'Mpo'
        Name          = 'MPO (Multiplane Overlay)'
        Detail        = 'A Windows display feature.'
        RestartText   = 'No restart needed.'
        RestartNeeded = $false
    }
    [pscustomobject]@{
        Id            = 'Hags'
        Name          = 'HAGS (Hardware-accelerated GPU scheduling)'
        # Text 15 of PUSH2-TEXTS-FOR-RICK-2026-10-03.md (Rick's "Yes"): HwSchMode 1 is off.
        Detail        = 'Turns hardware-accelerated GPU scheduling off.'
        RestartText   = 'Needs a restart.'
        RestartNeeded = $true
    }
    [pscustomobject]@{
        Id            = 'PowerPlan'
        Name          = 'Power plan'
        Detail        = 'The active Windows power plan.'
        RestartText   = 'No restart needed.'
        RestartNeeded = $false
    }
)

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

function Get-SimRigViewElement {
    <#
        .SYNOPSIS
        Looks up a named element in $script:View, or returns $null and logs
        a verbose message when the view has not been initialized or the
        name is missing.
    #>
    [CmdletBinding()]
    [OutputType([object])]
    param(
        [Parameter(Mandatory)]
        [string]$Name
    )

    if (-not (Test-Path variable:script:View) -or $null -eq $script:View) {
        Write-Verbose "SimRigConsole.View: view not initialized, cannot resolve '$Name'."
        return $null
    }

    if (-not $script:View.ContainsKey($Name)) {
        Write-Verbose "SimRigConsole.View: no element named '$Name' in the view."
        return $null
    }

    return $script:View[$Name]
}

function Get-TuningItemInfo {
    <#
        .SYNOPSIS
        Returns the four Apply tuning rows' fixed text (Name, Detail,
        RestartText, RestartNeeded). Pure data, no engine or system
        calls: the controller adds Value ('now -> new') and Verdict from
        engine output.
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param()

    return , @($script:TuningItems)
}

function Get-TuningRefusedDetail {
    <#
        .SYNOPSIS
        Returns the row Detail text for a tuning item whose write was
        refused because iRacing, a CapFrameX capture or OBS was running
        (flag 7).
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('iRacing', 'A CapFrameX capture', 'OBS')]
        [string]$Reason
    )

    return "Refused. $Reason is running."
}

function Get-TuningRefusedBanner {
    <#
        .SYNOPSIS
        Returns the banner Title and Text for Apply tuning refused
        because iRacing, a CapFrameX capture or OBS is running (flag 7).
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param()

    return [pscustomobject]@{
        Title = 'Cannot apply tuning now'
        Text  = 'iRacing, a CapFrameX capture, or OBS is running. Close it and try again.'
    }
}

# ---------------------------------------------------------------------------
# View functions
# ---------------------------------------------------------------------------

function Initialize-ConsoleView {
    <#
        .SYNOPSIS
        Parses the console XAML, resolves every named element and creates
        the three bound collections. Returns the Window.
    #>
    [CmdletBinding()]
    [OutputType([object])]
    param(
        [Parameter(Mandatory)]
        [string]$Xaml
    )

    Add-Type -AssemblyName PresentationFramework
    Add-Type -AssemblyName PresentationCore
    Add-Type -AssemblyName WindowsBase
    Add-Type -AssemblyName UIAutomationTypes

    $window = [System.Windows.Markup.XamlReader]::Parse($Xaml)

    $names = @(
        'TxtTitle', 'TxtSubtitle', 'TxtRig', 'TxtSession',
        'Step1', 'Step2', 'Step3', 'Step4', 'Step5',
        'StepText1', 'StepText2', 'StepText3', 'StepText4', 'StepText5',
        'Banner', 'BannerIcon', 'BannerTitle', 'BannerText',
        'BtnDryRun', 'BtnStart', 'BtnStartTools', 'BtnStartAnyway', 'BtnStartAnywayTools', 'BtnFixGpu', 'BtnRecheck',
        'BtnEndSession', 'BtnRestore', 'BtnFix', 'BtnRaceAnyway', 'BtnQuietAgain', 'BtnUndo',
        'BtnPush', 'BtnSaveLatencyMon', 'BtnOpenFolder', 'BtnOpenReport', 'BtnOpenLog',
        'BtnApplyTuning', 'BtnUndoTuning',
        'TuningConfirmDialog', 'TuningConfirmTitle', 'TuningConfirmText', 'TuningTickList',
        'BtnTuningConfirmApply', 'BtnTuningConfirmCancel',
        'ListLeftTitle', 'CheckList', 'ListRightTitle', 'Timeline', 'SideKeys',
        'TxtVerdict', 'TxtStatusLeft', 'TxtStatusRight', 'AboutIcon'
    ) + $script:MainScreenNames + $script:V42ContractNames

    $view = @{}
    foreach ($name in $names) {
        $element = $window.FindName($name)
        if ($null -eq $element) {
            Write-Verbose "Initialize-ConsoleView: XAML is missing named element '$name'."
            continue
        }
        $view[$name] = $element
    }
    $script:View = $view

    $script:CheckRows = [System.Collections.ObjectModel.ObservableCollection[object]]::new()
    $script:TimelineRows = [System.Collections.ObjectModel.ObservableCollection[object]]::new()
    $script:SideRows = [System.Collections.ObjectModel.ObservableCollection[object]]::new()

    $checkList = Get-SimRigViewElement -Name 'CheckList'
    if ($null -ne $checkList) { $checkList.ItemsSource = $script:CheckRows }

    $timeline = Get-SimRigViewElement -Name 'Timeline'
    if ($null -ne $timeline) { $timeline.ItemsSource = $script:TimelineRows }

    $sideKeys = Get-SimRigViewElement -Name 'SideKeys'
    if ($null -ne $sideKeys) { $sideKeys.ItemsSource = $script:SideRows }

    Initialize-ScreenText
    Initialize-ViewIcon -Window $window

    return $window
}

function Initialize-ViewIcon {
    <#
        .SYNOPSIS
        Puts the app icon on the window - so the taskbar and Alt+Tab show the road
        rather than the PowerShell logo - and on the About screen.

        .DESCRIPTION
        Both shortcuts start pwsh.exe, so without this the running window is a
        PowerShell window as far as Windows is concerned, whatever the shortcut's
        own icon says. The .lnk icon only fixes the desktop.

        Named Initialize-, not Set-: the view's verb contract allows Initialize,
        Show, Hide, Add, Invoke and Get, and it exists to stop this file turning
        into something that writes. Putting an icon on a window it just built is
        part of building it.

        Best effort by design. A missing or unreadable icon file is a cosmetic
        problem, and the console opening is not negotiable: the catch logs and
        carries on. The file sits beside this script, so the path comes from
        $PSScriptRoot rather than the working folder, which a shortcut can set to
        anywhere.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)] $Window)

    try {
        $iconPath = Join-Path -Path $PSScriptRoot -ChildPath 'simrig.ico'
        if (-not (Test-Path -LiteralPath $iconPath)) { return }
        $uri = [System.Uri]::new($iconPath)
        $decoder = [System.Windows.Media.Imaging.BitmapDecoder]::Create(
            $uri,
            [System.Windows.Media.Imaging.BitmapCreateOptions]::None,
            [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad)

        # 32 for the window: Windows reuses this one image for the title bar and
        # for the taskbar and Alt+Tab card, so it is one compromise either way.
        # The taskbar and Alt+Tab are bigger and looked at more, and our 32 frame
        # downscales to 16 better than the 256 frame does.
        $Window.Icon = Get-ViewIconFrame -Decoder $decoder -Size 32

        $aboutIcon = Get-SimRigViewElement -Name 'AboutIcon'
        if ($null -ne $aboutIcon) {
            # The About image is 40 px, so 48 down rather than 32 up.
            $aboutIcon.Source = Get-ViewIconFrame -Decoder $decoder -Size 48
        }
    }
    catch {
        Write-Verbose ('Initialize-ViewIcon: {0}' -f $_.Exception.Message)
    }
}

function Get-ViewIconFrame {
    <#
        .SYNOPSIS
        Picks the frame of a multi-frame .ico that suits a given display size.

        .DESCRIPTION
        BitmapFrame::Create on an .ico URI returns the FIRST frame in the file,
        not the best one. Ours are written smallest first, so every caller was
        silently getting the 16 px frame - and the About screen was showing a
        16 px drawing blown up to 40, which is why it looked like a smudge with
        a red arrow in it while the 48 px frame sitting in the same file was
        fine. Nothing reported an error; it just looked wrong.

        Prefers the smallest frame at or above the wanted size, because scaling
        a drawing down keeps more of it than scaling one up. Falls back to the
        largest frame when nothing is big enough.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] $Decoder,
        [Parameter(Mandatory)] [int] $Size
    )

    $frames = @($Decoder.Frames)
    if ($frames.Count -eq 0) { return $null }
    $atOrAbove = @($frames | Where-Object { $_.PixelWidth -ge $Size } | Sort-Object -Property PixelWidth)
    if ($atOrAbove.Count -gt 0) { return $atOrAbove[0] }
    return @($frames | Sort-Object -Property PixelWidth)[-1]
}

function Show-Heading {
    <#
        .SYNOPSIS
        Sets the screen heading and sub line.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Title,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Subtitle
    )

    $titleElement = Get-SimRigViewElement -Name 'TxtTitle'
    if ($null -ne $titleElement) { $titleElement.Text = $Title }

    $subtitleElement = Get-SimRigViewElement -Name 'TxtSubtitle'
    if ($null -ne $subtitleElement) { $subtitleElement.Text = $Subtitle }
}

function Show-HeaderMeta {
    <#
        .SYNOPSIS
        Sets the header meta lines: rig name and session label.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Rig,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Session
    )

    $rigElement = Get-SimRigViewElement -Name 'TxtRig'
    if ($null -ne $rigElement) { $rigElement.Text = $Rig }

    $sessionElement = Get-SimRigViewElement -Name 'TxtSession'
    if ($null -ne $sessionElement) { $sessionElement.Text = $Session }
}

function Show-StepState {
    <#
        .SYNOPSIS
        Sets the state word and colours for one stepper cell.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateRange(1, 5)]
        [int]$Step,

        [Parameter(Mandatory)]
        [ValidateSet('Waiting', 'Current', 'Done', 'Failed')]
        [string]$State,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Text
    )

    $cell = Get-SimRigViewElement -Name "Step$Step"
    $textElement = Get-SimRigViewElement -Name "StepText$Step"

    if ($null -ne $textElement) {
        $textElement.Text = $Text
    }

    if ($null -eq $cell) {
        return
    }

    $barBrushKey = switch ($State) {
        'Done' { 'SystemFillColorSuccessBrush' }
        'Current' { 'AccentFillColorDefaultBrush' }
        'Failed' { 'SystemFillColorCriticalBrush' }
        default { 'ControlStrokeColorDefaultBrush' }
    }

    $barBrush = $cell.TryFindResource($barBrushKey)
    $grid = $cell.Child
    if ($null -ne $grid -and $grid.Children.Count -ge 2) {
        $bar = $grid.Children[1]
        if ($null -ne $barBrush) { $bar.Background = $barBrush }
    }

    if ($State -eq 'Current') {
        $cardBrush = $cell.TryFindResource('CardBackgroundFillColorDefaultBrush')
        if ($null -ne $cardBrush) { $cell.Background = $cardBrush }
    }
    else {
        $cell.Background = $null
    }
}

function Show-Banner {
    <#
        .SYNOPSIS
        Sets the InfoBar-style banner: background, icon glyph and text.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('Ok', 'Bad', 'Warn', 'Info')]
        [string]$Kind,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Title,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Text
    )

    $banner = Get-SimRigViewElement -Name 'Banner'
    $iconElement = Get-SimRigViewElement -Name 'BannerIcon'
    $titleElement = Get-SimRigViewElement -Name 'BannerTitle'
    $textElement = Get-SimRigViewElement -Name 'BannerText'

    if ($null -ne $titleElement) { $titleElement.Text = $Title }
    if ($null -ne $textElement) { $textElement.Text = $Text }

    $glyph = switch ($Kind) {
        'Ok' { [char]0x2713 }
        'Bad' { '!' }
        'Warn' { '!' }
        default { 'i' }
    }
    if ($null -ne $iconElement) { $iconElement.Text = $glyph }

    if ($null -eq $banner) {
        return
    }
    # Design C (beta.2 P5): the banner is not in the picture of the main screen. It shows only while it has a message
    # (a Dry run result, an error), and is hidden again when both texts are empty.
    $banner.Visibility = $(if ([string]::IsNullOrEmpty($Title) -and [string]::IsNullOrEmpty($Text)) { [System.Windows.Visibility]::Collapsed } else { [System.Windows.Visibility]::Visible })

    $brushKey = switch ($Kind) {
        'Ok' { 'SystemFillColorSuccessBackgroundBrush' }
        'Bad' { 'SystemFillColorCriticalBackgroundBrush' }
        'Warn' { 'SystemFillColorCautionBackgroundBrush' }
        default { 'SystemFillColorAttentionBackgroundBrush' }
    }

    $brush = $banner.TryFindResource($brushKey)
    if ($null -ne $brush) { $banner.Background = $brush }
}

function Show-CheckRow {
    <#
        .SYNOPSIS
        Replaces the left check/restore list with the given rows and sets
        the left group title.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]]$Row,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Title
    )

    $titleElement = Get-SimRigViewElement -Name 'ListLeftTitle'
    if ($null -ne $titleElement) { $titleElement.Text = $Title }

    if (-not (Test-Path variable:script:CheckRows) -or $null -eq $script:CheckRows) {
        Write-Verbose 'Show-CheckRow: view not initialized, nothing to update.'
        return
    }

    $script:CheckRows.Clear()
    foreach ($item in $Row) {
        $script:CheckRows.Add($item)
    }
}

function Add-TimelineEntry {
    <#
        .SYNOPSIS
        Appends one entry to the timeline, keeping the last 500.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Time,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Message,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Severity
    )

    if (-not (Test-Path variable:script:TimelineRows) -or $null -eq $script:TimelineRows) {
        Write-Verbose 'Add-TimelineEntry: view not initialized, nothing to update.'
        return
    }

    $entry = [pscustomobject]@{
        Time     = $Time
        Message  = $Message
        Severity = $Severity
    }
    $script:TimelineRows.Add($entry)

    while ($script:TimelineRows.Count -gt 500) {
        $script:TimelineRows.RemoveAt(0)
    }
}

function Show-SideKey {
    <#
        .SYNOPSIS
        Replaces the right panel's key/value rows and sets its title.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]]$Row,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Title
    )

    $titleElement = Get-SimRigViewElement -Name 'ListRightTitle'
    if ($null -ne $titleElement) { $titleElement.Text = $Title }

    if (-not (Test-Path variable:script:SideRows) -or $null -eq $script:SideRows) {
        Write-Verbose 'Show-SideKey: view not initialized, nothing to update.'
        return
    }

    $script:SideRows.Clear()
    foreach ($item in $Row) {
        $script:SideRows.Add($item)
    }
}

function Show-Verdict {
    <#
        .SYNOPSIS
        Sets the one-line restore verdict. $Green $null hides it, $true
        colours it success, $false colours it critical.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Text,

        [Parameter(Mandatory)]
        [AllowNull()]
        [Nullable[bool]]$Green
    )

    $textElement = Get-SimRigViewElement -Name 'TxtVerdict'
    if ($null -eq $textElement) {
        return
    }

    if ($null -eq $Green) {
        $textElement.Text = ''
        $textElement.Visibility = [System.Windows.Visibility]::Collapsed
        return
    }

    $textElement.Text = $Text
    $textElement.Visibility = [System.Windows.Visibility]::Visible

    $brushKey = if ($Green) { 'SystemFillColorSuccessBrush' } else { 'SystemFillColorCriticalBrush' }
    $brush = $textElement.TryFindResource($brushKey)
    if ($null -ne $brush) { $textElement.Foreground = $brush }
}

function Show-StatusBar {
    <#
        .SYNOPSIS
        Sets the status bar's left and right text.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Left,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Right
    )

    $leftElement = Get-SimRigViewElement -Name 'TxtStatusLeft'
    if ($null -ne $leftElement) { $leftElement.Text = $Left }

    $rightElement = Get-SimRigViewElement -Name 'TxtStatusRight'
    if ($null -ne $rightElement) { $rightElement.Text = $Right }
}

# The buttons that write the values of known-good.psd1. They are shown only where
# the selected profile has the key Values.TuningFromKnownGood (blocker 4, push 1 of
# the unit tune).
$script:TuningButtonNames = @('BtnFixGpu', 'BtnApplyTuning', 'BtnUndoTuning')

function Get-SimRigTuningAllowed {
    <#
        .SYNOPSIS
        The rule of the window: true only when the console set $script:TuningAllowed to
        $true. A rule that is not set is "not allowed" (the safe direction), not an error.

        .DESCRIPTION
        One place for the read, for Show-ButtonSet and the automatic steering fix (Cowork,
        after the REVIEW at 6125ee8). The view and the console run in strict mode, where a
        plain read of a variable that is not set throws, and the screenshot tool and the
        self-test load the view and do not set it (the workflow screens, run 37118149997).
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param()
    # Only the boolean $true. With -eq $true the number 1 and the text 'true' were allowed
    # also (REVIEW at 564807b, M6).
    $value = Get-Variable -Name TuningAllowed -Scope Script -ValueOnly -ErrorAction SilentlyContinue
    return ($value -is [bool] -and $value)
}

function Get-SimRigViewFlag {
    <#
        .SYNOPSIS
        Push 2 of the unit tune, step 7b: true only when the console set the script variable of
        this name to the boolean $true. A variable that is not set is false (the safe direction),
        as in Get-SimRigTuningAllowed.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)] [ValidateSet('TuningOffered', 'TuningMarkerPresent')] [string] $Name)
    $value = Get-Variable -Name $Name -Scope Script -ValueOnly -ErrorAction SilentlyContinue
    return ($value -is [bool] -and $value)
}

function Get-ButtonSetName {
    <#
        .SYNOPSIS
        The buttons of a mode and its accent, with the tuning buttons left out when
        tuning is not allowed on this PC. Pure, so the rule is testable without a
        window.

        .DESCRIPTION
        On a PC that is not the rig, NotReadyGpu is NotReady: its accent is Fix GPU
        steering, a button that is not shown there. The elevated step refuses the
        three operations also, so this is not the only guard.

        Push 2 of the unit tune, step 7b: TuningAllowed (the rig) decides Fix GPU steering.
        TuningOffered (the rig or a supported PC) decides Apply tuning. UndoOffered decides Undo
        tuning: the console gives it also when the marker is there, because a way back does not
        depend on the check that allowed the write (design section 6). Each one that is not given
        is the value of the one before it, so a call with TuningAllowed only is as before.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('Preflight', 'NotReady', 'NotReadyGpu', 'Busy', 'Watching', 'Restored', 'RestoredRed', 'Pushed', 'QuietAgain')]
        [string] $Mode,
        [Parameter(Mandatory)] [bool] $TuningAllowed,
        [bool] $TuningOffered,
        [bool] $UndoOffered
    )

    $offered = if ($PSBoundParameters.ContainsKey('TuningOffered')) { $TuningOffered } else { $TuningAllowed }
    $undo = if ($PSBoundParameters.ContainsKey('UndoOffered')) { $UndoOffered } else { $offered }
    $effective = if (-not $TuningAllowed -and $Mode -eq 'NotReadyGpu') { 'NotReady' } else { $Mode }
    $names = @($script:ButtonModeMap[$effective])
    if (-not $TuningAllowed) { $names = @($names | Where-Object { $_ -ne 'BtnFixGpu' }) }
    if (-not $offered) { $names = @($names | Where-Object { $_ -ne 'BtnApplyTuning' }) }
    if (-not $undo) { $names = @($names | Where-Object { $_ -ne 'BtnUndoTuning' }) }
    return [pscustomobject]@{ Mode = $effective; Name = $names; Accent = (Get-ButtonModeAccent -Mode $effective) }
}

function Invoke-RestoreFollowUp {
    <#
        .SYNOPSIS
        Runs the steps that come after a restore returned a verdict (the screen, the report), each one
        guarded, and returns the end mode that the VERDICT decides.

        .DESCRIPTION
        2026-11-08: the report write threw after a restore that had worked, and the console called the
        whole restore "elevated step failed". Once a verdict exists, nothing after it may change what
        the restore was. A step that throws becomes a warning (and -OnWarn, which the console uses to
        log it and put the buttons up); the mode comes from Get-SimRigRestoreEndMode and from nothing
        else. The console and the self-test call this same function, so the self-test's "report write
        throws" fixture exercises the guard that the console runs.

        -Step is a list of objects with Stage (text) and Action (script block).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [AllowNull()] $Verdict,
        [Parameter(Mandatory)] [object[]] $Step,
        [scriptblock] $OnWarn
    )

    $mode = Get-SimRigRestoreEndMode -Verdict $Verdict
    $warning = [System.Collections.Generic.List[object]]::new()
    foreach ($s in $Step) {
        try { & $s.Action }
        catch {
            $warning.Add([pscustomobject]@{ Stage = [string]$s.Stage; Message = $_.Exception.Message })
            if ($OnWarn) {
                try { & $OnWarn $s.Stage $_ $mode }
                catch { $warning.Add([pscustomobject]@{ Stage = 'warning handler'; Message = $_.Exception.Message }) }
            }
        }
    }
    return [pscustomobject]@{ Mode = $mode; Warning = $warning.ToArray() }
}

function Get-ButtonSetRaceWay {
    <#
        .SYNOPSIS
        The buttons of a mode that lead on to a race; empty when the mode is a dead end. Pure, so the
        self-test and the tests ask the same question: "does this end state still let him race?"

        .DESCRIPTION
        The ways on are Start (and its capture-tools form), Start anyway, Race anyway, Quiet again, and
        Re-check, which runs the preflight and so leads to Start. A mode that offers none of them is a
        dead end. On 2026-11-08 the Restore-needs-you screen was one: Fix, Restore, Undo and Open log.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('Preflight', 'NotReady', 'NotReadyGpu', 'Busy', 'Watching', 'Restored', 'RestoredRed', 'Pushed', 'QuietAgain')]
        [string] $Mode
    )
    $ways = @('BtnStart', 'BtnStartTools', 'BtnStartAnyway', 'BtnStartAnywayTools', 'BtnRaceAnyway', 'BtnQuietAgain', 'BtnRecheck')
    $names = @((Get-ButtonSetName -Mode $Mode -TuningAllowed $false).Name)
    return @($names | Where-Object { $ways -contains $_ })
}

function Show-ButtonSet {
    <#
        .SYNOPSIS
        Shows only the buttons that belong to the given mode; collapses
        every other known button.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('Preflight', 'NotReady', 'NotReadyGpu', 'Busy', 'Watching', 'Restored', 'RestoredRed', 'Pushed', 'QuietAgain')]
        [string]$Mode
    )

    # The rule is set by the console from the selected profile. When it is not set, no
    # tuning button is shown: the safe direction (Get-SimRigTuningAllowed).
    # Step 7b: the same safe read for the two values of a supported PC and of the marker.
    $offered = Get-SimRigViewFlag -Name TuningOffered
    $set = Get-ButtonSetName -Mode $Mode -TuningAllowed (Get-SimRigTuningAllowed) -TuningOffered $offered `
        -UndoOffered ($offered -or (Get-SimRigViewFlag -Name TuningMarkerPresent))
    $visibleNames = $set.Name
    $accentName = Get-ButtonModeAccent -Mode $set.Mode
    $accentStyle = $null
    if ($accentName) {
        $window = Get-SimRigViewElement -Name 'TxtTitle'
        if ($null -ne $window) { $accentStyle = $window.TryFindResource('AccentButtonStyle') }
    }

    foreach ($name in $script:AllButtonNames) {
        $button = Get-SimRigViewElement -Name $name
        if ($null -eq $button) {
            continue
        }
        if ($visibleNames -contains $name) {
            $button.Visibility = [System.Windows.Visibility]::Visible
        }
        else {
            $button.Visibility = [System.Windows.Visibility]::Collapsed
        }
        # $null puts the button back on the theme's implicit style. Set every time
        # rather than only on the accent button: a mode change has to take the accent
        # off the last mode's button, or two of them glow.
        $button.Style = if ($name -eq $accentName) { $accentStyle } else { $null }
    }
    # Design C (beta.2 P5): the main screen follows the mode.
    Invoke-MainScreenUpdate -Mode $Mode
}

function Get-SimRigMainScreen {
    <#
        .SYNOPSIS
        What the main screen shows in one state (design C, beta.2 P5): the ring, the title, the one line, the note,
        the one main button, the small links, the steps and the status bar. Pure: it reads nothing and touches no
        window, so every state is tested with the exact words.

        .DESCRIPTION
        -Text is the table of words (SimRig.Strings.ps1, $script:SimRigStrings), given in, so that this file does not
        depend on it. -Facts holds the numbers of the moment; a key that is missing has a neutral default:
          ProblemCount, NoteCount, NoteText   the checks: things to look at, notes that are safe to ignore, and the first note sentence
          Step, Total                         the progress of a change or of a put back ("12 of 55")
          ElapsedSeconds                      the race time on the ring
          TurnedBack                          settings that Windows turned back on during the race
          PutBack, PutBackTotal, NotPutBack   the result of the put back
          LogsOnShare                         $true, $false, or $null when not known
          CheckedAt, OkCount                  the last check ("18:01", 113)
          IRacing                             'running', 'not running' or 'closed'
          TraceText                           the trace item of the status bar, or empty for "Trace: off"
        The Action of the main button and of each link is a key that the controller maps to a handler:
        Start, Recheck, StartAnyway, EndSession, RaceAgain, OpenReport, TryAgain, PutBack, RaceAnyway, QuietAgain, ShowDetails.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', 'Text', Justification = 'Used inside the scriptblock $word, which the analyzer does not follow.')]
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('Reading', 'ReadFailed', 'Checking', 'Ready', 'NotReady', 'Changing', 'Racing', 'PuttingBack', 'DoneGood', 'DoneBad', 'Unfinished', 'QuietAgain')]
        [string] $State,
        [Parameter(Mandatory)] [hashtable] $Text,
        [hashtable] $Facts = @{}
    )

    $fact = { param([string] $Key, $Default) if ($Facts.ContainsKey($Key) -and $null -ne $Facts[$Key]) { $Facts[$Key] } else { $Default } }
    $word = { param([string] $Key) if ($Text.ContainsKey($Key)) { [string]$Text[$Key] } else { $Key } }
    $problems = [int](& $fact 'ProblemCount' 0)
    $notes = [int](& $fact 'NoteCount' 0)
    $noteText = [string](& $fact 'NoteText' '')
    $step = (& $fact 'Step' $null)
    $total = (& $fact 'Total' $null)
    $hasCount = ($null -ne $step -and $null -ne $total)
    $turnedBack = [int](& $fact 'TurnedBack' 0)
    $putBack = (& $fact 'PutBack' $null)
    $putBackTotal = (& $fact 'PutBackTotal' $null)
    $notPutBack = [int](& $fact 'NotPutBack' 0)
    $logs = (& $fact 'LogsOnShare' $null)
    $checkedAt = [string](& $fact 'CheckedAt' '')
    $okCount = [int](& $fact 'OkCount' 0)
    # The console keeps a token (running, not running, closed); the words are in the strings file.
    $iracingWord = { param([string] $Token) & $word $(switch ($Token) { 'running' { 'Main_IRacing_Running' } 'closed' { 'Main_IRacing_Closed' } default { 'Main_IRacing_NotRunning' } }) }
    $iracing = & $iracingWord ([string](& $fact 'IRacing' 'not running'))
    $traceText = [string](& $fact 'TraceText' '')
    $elapsed = [int](& $fact 'ElapsedSeconds' 0)

    $link = { param([string] $Key, [string] $Action) [pscustomobject]@{ Text = (& $word $Key); Action = $Action } }
    $ring = { param([string] $Kind, [double] $Fraction, [string] $Center, [string] $Label) [pscustomobject]@{ Kind = $Kind; Fraction = $Fraction; Center = $Center; Label = $Label } }

    $title = ''; $line = ''; $main = $null; $links = @(); $ringValue = $null; $stepNow = 0; $showOptions = $false
    $pill = [pscustomobject]@{ Text = (& $word 'Main_Bar_Normal'); Color = 'Green' }
    $checkedText = if ($checkedAt) {
        if ($notes -gt 0) { (& $word 'Main_Bar_CheckedNote') -f $checkedAt, ($(if ($notes -eq 1) { & $word 'Main_Bar_NoteOne' } else { (& $word 'Main_Bar_NoteMany') -f $notes })) }
        else { (& $word 'Main_Bar_Checked') -f $checkedAt, $okCount }
    } else { & $word 'Main_Bar_CheckedNoTime' }
    $traceItem = if ($traceText) { $traceText } else { & $word 'Main_Bar_TraceOff' }
    $barItem = @(((& $word 'Main_Bar_IRacing') -f $iracing), $checkedText, $traceItem)

    switch ($State) {
        'Reading' {
            $title = & $word 'Startup_ReadingTitle'; $line = & $word 'Startup_ReadingLine'
            $ringValue = & $ring 'Working' 0.25 '...' (& $word 'Main_Ring_Working')
        }
        'ReadFailed' {
            $title = & $word 'Startup_ReadingFailedTitle'; $line = & $word 'Startup_ReadingFailedLine'
            $main = [pscustomobject]@{ Text = (& $word 'Startup_ReadingFailedMain'); Action = 'CheckAgain' }
            $ringValue = & $ring 'Warn' 1.0 '!' (& $word 'Main_Ring_Warn')
        }
        'Checking' {
            $title = & $word 'Main_Checking_Title'; $line = & $word 'Main_Checking_Line'
            $ringValue = & $ring 'Working' 0.25 '...' (& $word 'Main_Ring_Working')
        }
        'Ready' {
            $title = & $word 'Main_Ready_Title'; $line = & $word 'Main_Ready_Line'
            $main = [pscustomobject]@{ Text = (& $word 'Main_Ready_Start'); Action = 'Start' }
            $links = @(& $link 'Main_Ready_Link' 'Recheck')
            $ringValue = & $ring 'Done' 1.0 ([string][char]0x2713) (& $word 'Main_Ring_Ready')
            $showOptions = $true
        }
        'NotReady' {
            $title = if ($problems -eq 1) { & $word 'Main_NotReady_One' } else { (& $word 'Main_NotReady_Many') -f $problems }
            $line = & $word 'Main_NotReady_Line'
            $main = [pscustomobject]@{ Text = (& $word 'Main_NotReady_Main'); Action = 'Recheck' }
            $links = @(& $link 'Main_NotReady_Link' 'StartAnyway')
            $ringValue = & $ring 'Warn' 1.0 '!' (& $word 'Main_Ring_Warn')
            $barItem[1] = if ($checkedAt) { (& $word 'Main_Bar_CheckedNote') -f $checkedAt, $title } else { & $word 'Main_Bar_CheckedNoTime' }
            $showOptions = $true
        }
        'Changing' {
            $title = & $word 'Main_Changing_Title'
            $line = if ($hasCount) { (& $word 'Main_Changing_Line') -f $step, $total } else { & $word 'Main_Changing_LineNoCount' }
            $ringValue = & $ring 'Working' $(if ($hasCount -and [double]$total -gt 0) { [Math]::Min(1.0, [double]$step / [double]$total) } else { 0.25 }) '...' (& $word 'Main_Ring_Working')
            $stepNow = 1
        }
        'Racing' {
            $title = & $word 'Main_Racing_Title'; $line = & $word 'Main_Racing_Line'
            $main = [pscustomobject]@{ Text = (& $word 'Main_Racing_Main'); Action = 'EndSession' }
            $clock = if ($elapsed -ge 3600) { '{0}:{1:00}:{2:00}' -f [int][Math]::Floor($elapsed / 3600), [int][Math]::Floor(($elapsed % 3600) / 60), ($elapsed % 60) }
            else { '{0:00}:{1:00}' -f [int][Math]::Floor($elapsed / 60), ($elapsed % 60) }
            $ringValue = & $ring 'Racing' 0.63 $clock ((& $word 'Main_Ring_Racing') -f $clock)
            $pill = [pscustomobject]@{ Text = (& $word 'Main_Bar_Off'); Color = 'Blue' }
            $stepNow = 2
            $barItem = @(((& $word 'Main_Bar_IRacing') -f $(if ($Facts.ContainsKey('IRacing')) { $iracing } else { & $iracingWord 'running' })), ((& $word 'Main_Bar_TurnedBack') -f $turnedBack), $traceItem)
        }
        'PuttingBack' {
            $title = & $word 'Main_Putting_Title'
            $line = if ($hasCount) { (& $word 'Main_Putting_Line') -f $step, $total } else { & $word 'Main_Putting_LineNoCount' }
            $ringValue = & $ring 'Working' $(if ($hasCount -and [double]$total -gt 0) { [Math]::Min(1.0, [double]$step / [double]$total) } else { 0.25 }) '...' (& $word 'Main_Ring_Working')
            $pill = [pscustomobject]@{ Text = (& $word 'Main_Bar_Off'); Color = 'Blue' }
            $stepNow = 3
        }
        'DoneGood' {
            $title = & $word 'Main_Done_Title'
            $line = if ($null -ne $putBack -and $null -ne $putBackTotal) { (& $word 'Main_Done_Line') -f $putBack, $putBackTotal } else { '' }
            if ($logs -eq $true) { $line += & $word 'Main_Done_LineShare' }
            $line = $line.Trim()
            $main = [pscustomobject]@{ Text = (& $word 'Main_Done_Main'); Action = 'RaceAgain' }
            $links = @(& $link 'Main_Done_Link' 'OpenReport')
            $ringValue = & $ring 'Done' 1.0 ([string][char]0x2713) (& $word 'Main_Ring_Done')
            $stepNow = 3
            $logItem = if ($logs -eq $true) { & $word 'Main_Bar_LogsShare' } else { & $word 'Main_Bar_LogsLocal' }
            $putItem = if ($null -ne $putBack -and $null -ne $putBackTotal) { (& $word 'Main_Bar_PutBack') -f $putBack, $putBackTotal } else { '' }
            $barItem = @(((& $word 'Main_Bar_IRacing') -f $(if ($Facts.ContainsKey('IRacing')) { $iracing } else { & $iracingWord 'closed' })), $putItem, $logItem)
        }
        'DoneBad' {
            $title = if ($notPutBack -eq 1) { & $word 'Main_DoneBad_One' } else { (& $word 'Main_DoneBad_Many') -f $notPutBack }
            $line = & $word 'Main_DoneBad_Line'
            $main = [pscustomobject]@{ Text = (& $word 'Main_DoneBad_Main'); Action = 'TryAgain' }
            $links = @(& $link 'Main_DoneBad_Link' 'PutBack')
            $ringValue = & $ring 'Bad' 1.0 '!' (& $word 'Main_Ring_Bad')
            $stepNow = 3
            $pill = [pscustomobject]@{ Text = (& $word 'Main_Bar_Off'); Color = 'Red' }
        }
        'QuietAgain' {
            # After a put back that the menu timeout started, when the sim starts again (2026-11-08).
            $title = & $word 'Main_QuietAgain_Title'; $line = & $word 'Main_QuietAgain_Line'
            $main = [pscustomobject]@{ Text = (& $word 'Main_QuietAgain_Main'); Action = 'QuietAgain' }
            $links = @(& $link 'Main_Done_Link' 'OpenReport')
            $ringValue = & $ring 'Warn' 1.0 '!' (& $word 'Main_Ring_Warn')
            $stepNow = 3
        }
        'Unfinished' {
            $title = & $word 'Main_Unfinished_Title'; $line = & $word 'Main_Unfinished_Line'
            $main = [pscustomobject]@{ Text = (& $word 'Main_Unfinished_Main'); Action = 'PutBack' }
            $links = @(& $link 'Main_Unfinished_Link' 'RaceAnyway')
            $ringValue = & $ring 'Warn' 1.0 '!' (& $word 'Main_Ring_Warn')
            $stepNow = 3
            $pill = [pscustomobject]@{ Text = (& $word 'Main_Bar_Off'); Color = 'Amber' }
        }
    }

    # A step that has its own words (the trace start and stop): the controller gives a title and a line, and they replace those of the busy state.
    $busyTitle = [string](& $fact 'BusyTitle' '')
    if ($busyTitle -and @('Checking', 'Changing', 'PuttingBack') -contains $State) { $title = $busyTitle; $line = [string](& $fact 'BusyLine' $line) }
    $note = $null
    $problemText = [string](& $fact 'ProblemText' '')
    if ($State -eq 'NotReady' -and $problemText) {
        $note = [pscustomobject]@{ Text = $problemText; DetailsText = (& $word 'Main_Note_Details'); DetailsAction = 'ShowDetails' }
    }
    if ($State -eq 'Ready' -and $notes -gt 0) {
        $note = [pscustomobject]@{
            Text       = if ($notes -eq 1) { (& $word 'Main_Note_One') -f $noteText } else { (& $word 'Main_Note_Many') -f $notes, $noteText }
            DetailsText = & $word 'Main_Note_Details'
            DetailsAction = 'ShowDetails'
        }
    }
    $stepName = @('Main_Step_Check', 'Main_Step_GetReady', 'Main_Step_Race', 'Main_Step_PutBack')
    $steps = @(0..3 | ForEach-Object { [pscustomobject]@{ Text = (& $word $stepName[$_]); Current = ($_ -eq $stepNow) } })
    return [pscustomobject]@{
        State       = $State
        Ring        = $ringValue
        Title       = $title
        Line        = $line
        Note        = $note
        Main        = $main
        Links       = @($links)
        ShowOptions = $showOptions
        Steps       = $steps
        Bar         = [pscustomobject]@{ Pill = $pill; Item = @($barItem) }
    }
}

# --------------------------------------------------------------------------
# The main screen, design C (beta.2 P5). The controller keeps calling Show-ButtonSet with a mode, as it always did;
# the mode, the busy kind and a few facts decide the state of the screen (Get-MainScreenState), the pure model gives
# its words (Get-SimRigMainScreen) and Show-MainScreen puts them in the window.
# --------------------------------------------------------------------------
$script:MainFacts = @{}
$script:MainBusyKind = 'Checking'
$script:MainOptionTools = $false
$script:MainLastMode = $null

function Add-MainScreenFact {
    <# Keeps one fact for the next screen (see Get-SimRigMainScreen for the keys). No window is touched. #>
    [CmdletBinding()]
    param([Parameter(Mandatory)] [string] $Key, [AllowNull()] $Value)
    $script:MainFacts[$Key] = $Value
}

function Get-MainScreenState {
    <#
        .SYNOPSIS
        The state of the main screen for a button mode (the controller's own vocabulary), the busy kind, and whether
        the start found an unfinished session. Pure.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('Preflight', 'NotReady', 'NotReadyGpu', 'Busy', 'Watching', 'Restored', 'RestoredRed', 'Pushed', 'QuietAgain')]
        [string] $Mode,
        [ValidateSet('Reading', 'ReadFailed', 'Checking', 'Changing', 'PuttingBack')]
        [string] $BusyKind = 'Checking',
        [bool] $Unfinished = $false
    )
    switch ($Mode) {
        'Preflight' { return 'Ready' }
        'NotReady' { return 'NotReady' }
        'NotReadyGpu' { return 'NotReady' }
        'Busy' { return $BusyKind }
        'Watching' { return 'Racing' }
        'Restored' { return 'DoneGood' }
        'RestoredRed' { if ($Unfinished) { return 'Unfinished' } else { return 'DoneBad' } }
        'Pushed' { return 'DoneGood' }
        'QuietAgain' { return 'QuietAgain' }
    }
}

function Get-MainActionButtonName {
    <#
        .SYNOPSIS
        The name of the old button whose click handler an action of the main screen runs. The handlers stay where they
        were; the old buttons are in the tree and not shown. A tick box decides between the plain start and the start
        with the capture tools. Pure.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('Start', 'Recheck', 'StartAnyway', 'EndSession', 'RaceAgain', 'OpenReport', 'TryAgain', 'PutBack', 'RaceAnyway', 'QuietAgain')]
        [string] $Action,
        [bool] $WithTools = $false
    )
    switch ($Action) {
        'Start' { if ($WithTools) { return 'BtnStartTools' } else { return 'BtnStart' } }
        'StartAnyway' { if ($WithTools) { return 'BtnStartAnywayTools' } else { return 'BtnStartAnyway' } }
        'Recheck' { return 'BtnRecheck' }
        'EndSession' { return 'BtnEndSession' }
        'RaceAgain' { return 'BtnRecheck' }
        'OpenReport' { return 'BtnOpenReport' }
        'TryAgain' { return 'BtnFix' }
        'PutBack' { return 'BtnRestore' }
        'RaceAnyway' { return 'BtnRaceAnyway' }
        'QuietAgain' { return 'BtnQuietAgain' }
    }
}

function Initialize-MainScreenWord {
    <#
        .SYNOPSIS
        The words of the line above the two tick boxes and of the two tick boxes (Main_Ready_Hint, Main_Option_Tools, Main_Option_Trace).
        .DESCRIPTION
        RIG-RESULT-P8 (2026-12-01) finding 4: the console wrote them in Initialize-MainScreen, which the picture tool of the five states does not run,
        so P5-Ready.png showed two empty tick boxes and no line. One function now, called by both. A name that is not in the window is skipped.
    #>
    [CmdletBinding()]
    param()
    $hint = Get-SimRigViewElement -Name 'TxtHint'
    $tools = Get-SimRigViewElement -Name 'ChkTools'
    $trace = Get-SimRigViewElement -Name 'ChkTrace'
    if ($null -ne $hint) { $hint.Text = (Get-SimRigString -Key 'Main_Ready_Hint') }
    if ($null -ne $tools) { $tools.Content = (Get-SimRigString -Key 'Main_Option_Tools') }
    if ($null -ne $trace) { $trace.Content = (Get-SimRigString -Key 'Main_Option_Trace') }
}

function Show-MainScreen {
    <#
        .SYNOPSIS
        Puts one main screen model (Get-SimRigMainScreen) in the window. Safe to call before the window exists or with a
        name that is not in the XAML: it does nothing for what is not there.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)] $Screen)

    $text = { param([string] $Name, [string] $Value) $e = Get-SimRigViewElement -Name $Name; if ($null -ne $e) { $e.Text = $Value } }
    $visible = { param([string] $Name, [bool] $On) $e = Get-SimRigViewElement -Name $Name; if ($null -ne $e) { $e.Visibility = $(if ($On) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed }) } }
    $brush = {
        param([string] $Color)
        $anchor = Get-SimRigViewElement -Name 'TxtMainTitle'
        if ($null -eq $anchor) { return $null }
        $key = switch ($Color) {
            'Green' { 'SystemFillColorSuccessBrush' } 'Blue' { 'AccentFillColorDefaultBrush' } 'Amber' { 'SystemFillColorCautionBrush' }
            'Red' { 'SystemFillColorCriticalBrush' } default { 'AccentFillColorDefaultBrush' }
        }
        $found = $anchor.TryFindResource($key)
        if ($null -eq $found -and $Color -eq 'Amber') { $found = [System.Windows.Media.Brushes]::DarkOrange }
        return $found
    }

    # The words. TxtTitle and TxtSubtitle (the old heading) are kept in step: other code and the tests read them.
    & $text 'TxtMainTitle' $Screen.Title
    & $text 'TxtMainLine' $Screen.Line
    & $text 'TxtTitle' $Screen.Title
    & $text 'TxtSubtitle' $Screen.Line

    # The ring.
    $ringKind = [string]$Screen.Ring.Kind
    $arc = Get-SimRigViewElement -Name 'RingArc'
    if ($null -ne $arc) {
        $ringColor = switch ($ringKind) { 'Done' { 'Green' } 'Racing' { 'Blue' } 'Warn' { 'Amber' } 'Bad' { 'Red' } default { 'Blue' } }
        $b = & $brush $ringColor
        if ($null -ne $b) { $arc.Stroke = $b }
        if ([double]$Screen.Ring.Fraction -ge 1.0) { $arc.StrokeDashArray = $null }
        else {
            # The dash is counted in stroke widths (10): the circle is 152 wide, so 47.75 of them go round.
            # RIG-RESULT-P8 finding 3: DoubleCollection::new(object[]) has no overload ("Cannot find an overload for new"), so the Racing screen threw.
            $dash = [System.Windows.Media.DoubleCollection]::new()
            $dash.Add([double]$Screen.Ring.Fraction * 47.75)
            $dash.Add(100.0)
            $arc.StrokeDashArray = $dash
        }
    }
    & $text 'TxtRingCenter' $Screen.Ring.Center
    $center = Get-SimRigViewElement -Name 'TxtRingCenter'
    if ($null -ne $center) { $center.FontSize = $(if ([string]$Screen.Ring.Center -match '^\d') { 34 } else { 64 }) }

    # The note and its link.
    & $visible 'NoteBox' ($null -ne $Screen.Note)
    if ($null -ne $Screen.Note) {
        & $text 'TxtNote' $Screen.Note.Text
        $details = Get-SimRigViewElement -Name 'BtnNoteDetails'
        if ($null -ne $details) { $details.Content = $Screen.Note.DetailsText; $details.Tag = [string]$Screen.Note.DetailsAction }
    }

    # The one main button and the links.
    $mainButton = Get-SimRigViewElement -Name 'BtnMain'
    if ($null -ne $mainButton) {
        $mainButton.Visibility = $(if ($null -ne $Screen.Main) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed })
        if ($null -ne $Screen.Main) { $mainButton.Content = $Screen.Main.Text; $mainButton.Tag = [string]$Screen.Main.Action }
    }
    $links = @($Screen.Links)
    foreach ($i in 0..1) {
        $b = Get-SimRigViewElement -Name ('BtnLink{0}' -f ($i + 1))
        if ($null -eq $b) { continue }
        if ($i -lt $links.Count) { $b.Content = $links[$i].Text; $b.Tag = [string]$links[$i].Action; $b.Visibility = [System.Windows.Visibility]::Visible }
        else { $b.Visibility = [System.Windows.Visibility]::Collapsed }
    }
    & $visible 'LinkRow' ($links.Count -gt 0)

    # The line and the two tick boxes before a race.
    & $visible 'OptionsPanel' ([bool]$Screen.ShowOptions)

    # The status bar.
    $stepIndex = 0
    foreach ($st in @($Screen.Steps)) {
        $e = Get-SimRigViewElement -Name ('BarStep{0}' -f $stepIndex)
        if ($null -ne $e) {
            $e.Text = [string]$st.Text
            $e.FontWeight = $(if ($st.Current) { [System.Windows.FontWeights]::Bold } else { [System.Windows.FontWeights]::Normal })
            $e.Opacity = $(if ($st.Current) { 1.0 } else { 0.6 })
        }
        $stepIndex++
    }
    & $text 'BarPillText' $Screen.Bar.Pill.Text
    $dot = Get-SimRigViewElement -Name 'BarDot'
    if ($null -ne $dot) { $b = & $brush ([string]$Screen.Bar.Pill.Color); if ($null -ne $b) { $dot.Fill = $b } }
    $itemIndex = 1
    foreach ($item in @($Screen.Bar.Item)) { & $text ('BarItem{0}' -f $itemIndex) ([string]$item); $itemIndex++ }
}

function Get-SimRigChangesPanel {
    <#
        .SYNOPSIS
        The panel "What SimRig changes" (design C, beta.2 P6): the intro, the groups with their items and pills, and the footer, for
        one phase (Before the race, Racing, Done). Pure: it reads nothing. The groups and the plain names come from the table
        QuietPlain of known-good.psd1 and from the quiet items of this PC, so the panel is built from the quiet list and not from a
        list in the window.

        .DESCRIPTION
        -Item: the quiet items that apply on this PC (each has Id, and Protected when Windows refuses the change). -Plain: the table
        QuietPlain (Id to Group and Name). -GroupOrder: the keys in the order the panel shows them. -Text: the words. -Facts: CheckedAt,
        ProtectedRan, PutBack, PutBackTotal. An item that has no entry in -Plain goes in a group "other" that the panel names with
        its own id, so that nothing the app changes is left out of the list. A group with no item is not shown. A group in which each
        item is protected shows the pill "Protected" while racing.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', 'Plain', Justification = 'Used inside the scriptblock $entryOf, which the analyzer does not follow.')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', 'Text', Justification = 'Used inside the scriptblock $word, which the analyzer does not follow.')]
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [AllowEmptyCollection()] [object[]] $Item = @(),
        [AllowNull()] $Plain,
        [Parameter(Mandatory)] [ValidateSet('Before', 'Racing', 'Done')] [string] $Phase,
        [Parameter(Mandatory)] [hashtable] $Text,
        [hashtable] $Facts = @{},
        [string[]] $GroupOrder = @('updates', 'maintenance', 'diagnostics', 'edge', 'defender', 'services', 'gamebar', 'devices', 'apps')
    )
    $word = { param([string] $Key) if ($Text.ContainsKey($Key)) { [string]$Text[$Key] } else { $Key } }
    $isProtected = { param($i) $null -ne $i -and $null -ne $i.PSObject.Properties['Protected'] -and $i.Protected -eq $true }
    $entryOf = { param($id) if ($null -ne $Plain -and $Plain -is [System.Collections.IDictionary] -and $Plain.Contains([string]$id)) { $Plain[[string]$id] } else { $null } }

    $byGroup = @{}
    foreach ($i in @($Item | Where-Object { $null -ne $_ })) {
        $e = & $entryOf $i.Id
        $key = if ($null -ne $e -and $e -is [System.Collections.IDictionary] -and $e.Contains('Group') -and $GroupOrder -contains [string]$e['Group']) { [string]$e['Group'] } else { 'other' }
        $name = if ($null -ne $e -and $e -is [System.Collections.IDictionary] -and $e.Contains('Name') -and -not [string]::IsNullOrWhiteSpace([string]$e['Name'])) { [string]$e['Name'] } else { [string]$i.Id }
        if (-not $byGroup.ContainsKey($key)) { $byGroup[$key] = [System.Collections.Generic.List[object]]::new() }
        $byGroup[$key].Add([pscustomobject]@{ Name = $name; Protected = [bool](& $isProtected $i) })
    }

    $groups = foreach ($key in (@($GroupOrder) + @('other'))) {
        if (-not $byGroup.ContainsKey($key)) { continue }
        $members = @($byGroup[$key].ToArray())
        $protectedCount = @($members | Where-Object { $_.Protected }).Count
        $allProtected = ($protectedCount -eq $members.Count)
        # The apps are closed, not turned off: they do not come back (review P6 fix 8). Their own words and pill, never "Back on".
        $descKey = if ($key -eq 'apps' -and $Phase -eq 'Racing') { 'Panel_Group_apps_DescRacing' } elseif ($key -eq 'apps' -and $Phase -eq 'Done') { 'Panel_Group_apps_DescDone' } else { 'Panel_Group_{0}_Desc' -f $key }
        $desc = if ($key -eq 'other') { '' } else { & $word $descKey }
        if ($protectedCount -gt 0) {
            $sentence = if ($allProtected -and $members.Count -gt 1) { (& $word 'Panel_Desc_Protected_All') -f $members.Count }
            elseif ($protectedCount -eq 1) { (& $word 'Panel_Desc_Protected_One') -f 1 }
            else { (& $word 'Panel_Desc_Protected_Many') -f $protectedCount }
            $desc = ($desc + ' ' + $sentence).Trim()
        }
        $pill = switch ($Phase) {
            'Before' { [pscustomobject]@{ Text = (& $word 'Panel_Pill_Will'); Color = 'Grey' } }
            'Done' { if ($key -eq 'apps') { [pscustomobject]@{ Text = (& $word 'Panel_Pill_NotReopened'); Color = 'Grey' } } else { [pscustomobject]@{ Text = (& $word 'Panel_Pill_Back'); Color = 'Green' } } }
            default { if ($allProtected) { [pscustomobject]@{ Text = (& $word 'Panel_Pill_Protected'); Color = 'Grey' } } elseif ($key -eq 'apps') { [pscustomobject]@{ Text = (& $word 'Panel_Pill_Closed'); Color = 'Blue' } } else { [pscustomobject]@{ Text = (& $word 'Panel_Pill_Off'); Color = 'Blue' } } }
        }
        [pscustomobject]@{
            Key   = $key
            Name  = (& $word ('Panel_Group_{0}_Name' -f $key))
            Count = $members.Count
            Desc  = $desc
            Pill  = $pill
            Item  = @($members | ForEach-Object { [pscustomobject]@{ Text = $(if ($_.Protected) { $_.Name + (& $word 'Panel_Protected_Suffix') } else { $_.Name }); Protected = $_.Protected } })
        }
    }
    $total = @($Item | Where-Object { $null -ne $_ }).Count
    $checkedAt = if ($Facts.ContainsKey('CheckedAt')) { [string]$Facts['CheckedAt'] } else { '' }
    $ran = if ($Facts.ContainsKey('ProtectedRan') -and $null -ne $Facts['ProtectedRan']) { [int]$Facts['ProtectedRan'] } else { 0 }
    $foot = switch ($Phase) {
        'Before' { if ($checkedAt) { (& $word 'Panel_Foot_Before') -f $checkedAt } else { & $word 'Panel_Foot_BeforeNone' } }
        'Racing' { if ($ran -eq 0) { & $word 'Panel_Foot_RacingNone' } elseif ($ran -eq 1) { & $word 'Panel_Foot_RacingOne' } else { (& $word 'Panel_Foot_RacingMany') -f $ran } }
        default {
            if ($Facts.ContainsKey('PutBack') -and $null -ne $Facts['PutBack'] -and $Facts.ContainsKey('PutBackTotal') -and $null -ne $Facts['PutBackTotal']) { (& $word 'Panel_Foot_Done') -f $Facts['PutBack'], $Facts['PutBackTotal'] } else { '' }
        }
    }
    return [pscustomobject]@{
        Title    = (& $word 'Panel_Title')
        Intro    = (& $word $(if ($byGroup.ContainsKey('apps') -and $Phase -in @('Racing', 'Done')) { 'Panel_Intro_{0}Apps' -f $Phase } else { 'Panel_Intro_{0}' -f $Phase }))
        Phase    = $Phase
        Group    = @($groups)
        Total    = $total
        ShowAll  = ((& $word 'Panel_ShowAll') -f $total)
        ShowFewer = (& $word 'Panel_ShowFewer')
        Footer   = $foot
    }
}

function Get-ChangesPanelPhase {
    <# The phase of the panel for a state of the main screen. Pure. #>
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string] $State)
    switch ($State) {
        'Racing' { return 'Racing' }
        'PuttingBack' { return 'Racing' }
        'Unfinished' { return 'Racing' }
        'DoneBad' { return 'Racing' }
        'DoneGood' { return 'Done' }
        'QuietAgain' { return 'Done' }
        default { return 'Before' }
    }
}

function Show-ChangesPanel {
    <#
        .SYNOPSIS
        Builds the groups of the panel in the window from a panel model (Get-SimRigChangesPanel) and shows it, or hides it. The group
        rows are made here, in code: a header button with a chevron, the name, the count, the description and the pill; the items are
        in two columns under it, shown by a click on the header and hidden by another. Safe with no window.
    #>
    [CmdletBinding()]
    param([AllowNull()] $Panel, [bool] $Visible = $true)
    $overlay = Get-SimRigViewElement -Name 'PanelOverlay'
    if ($null -eq $overlay) { return }
    if (-not $Visible -or $null -eq $Panel) { $overlay.Visibility = [System.Windows.Visibility]::Collapsed; return }
    $anchor = Get-SimRigViewElement -Name 'TxtPanelTitle'
    $text = { param([string] $Name, [string] $Value) $e = Get-SimRigViewElement -Name $Name; if ($null -ne $e) { $e.Text = $Value } }
    & $text 'TxtPanelTitle' $Panel.Title
    & $text 'TxtPanelIntro' $Panel.Intro
    & $text 'TxtPanelFoot' $Panel.Footer
    $showAll = Get-SimRigViewElement -Name 'BtnPanelShowAll'
    if ($null -ne $showAll) { $showAll.Content = $Panel.ShowAll; $showAll.Tag = 'all' }
    $groupHost = Get-SimRigViewElement -Name 'PanelGroups'
    if ($null -ne $groupHost) {
        $groupHost.Children.Clear()
        $secondary = $anchor.TryFindResource('TextFillColorSecondaryBrush')
        $stroke = $anchor.TryFindResource('ControlStrokeColorDefaultBrush')
        $pillBrush = {
            param([string] $Color)
            switch ($Color) { 'Blue' { $anchor.TryFindResource('AccentFillColorDefaultBrush') } 'Green' { $anchor.TryFindResource('SystemFillColorSuccessBrush') } default { $secondary } }
        }
        foreach ($g in @($Panel.Group)) {
            $block = [System.Windows.Controls.StackPanel]::new()
            $block.Margin = [System.Windows.Thickness]::new(0, 0, 0, 2)
            $header = [System.Windows.Controls.Button]::new()
            $header.HorizontalContentAlignment = [System.Windows.HorizontalAlignment]::Stretch
            $header.Background = [System.Windows.Media.Brushes]::Transparent
            $header.BorderThickness = [System.Windows.Thickness]::new(0, 1, 0, 0)
            if ($null -ne $stroke) { $header.BorderBrush = $stroke }
            $row = [System.Windows.Controls.Grid]::new()
            foreach ($w in @('Auto', '*', 'Auto')) {
                $c = [System.Windows.Controls.ColumnDefinition]::new()
                $c.Width = if ($w -eq '*') { [System.Windows.GridLength]::new(1, [System.Windows.GridUnitType]::Star) } else { [System.Windows.GridLength]::Auto }
                [void]$row.ColumnDefinitions.Add($c)
            }
            $chev = [System.Windows.Controls.TextBlock]::new()
            $chev.Text = [string][char]0x25B8; $chev.Margin = [System.Windows.Thickness]::new(0, 2, 10, 0); $chev.FontSize = 12
            [System.Windows.Controls.Grid]::SetColumn($chev, 0)
            $mid = [System.Windows.Controls.StackPanel]::new()
            [System.Windows.Controls.Grid]::SetColumn($mid, 1)
            $nameBlock = [System.Windows.Controls.TextBlock]::new()
            $nameBlock.Text = if ($g.Name) { '{0} ({1})' -f $g.Name, $g.Count } else { '({0})' -f $g.Count }
            $nameBlock.FontWeight = [System.Windows.FontWeights]::SemiBold; $nameBlock.FontSize = 14; $nameBlock.TextWrapping = [System.Windows.TextWrapping]::Wrap
            $descBlock = [System.Windows.Controls.TextBlock]::new()
            $descBlock.Text = $g.Desc; $descBlock.FontSize = 12; $descBlock.TextWrapping = [System.Windows.TextWrapping]::Wrap
            if ($null -ne $secondary) { $descBlock.Foreground = $secondary }
            [void]$mid.Children.Add($nameBlock); [void]$mid.Children.Add($descBlock)
            # A pill is a Border with a background and a rounded corner (the design), not coloured text (review P6 notes).
            $pillText = [System.Windows.Controls.TextBlock]::new()
            $pillText.Text = $g.Pill.Text; $pillText.FontSize = 12; $pillText.FontWeight = [System.Windows.FontWeights]::SemiBold
            $pill = [System.Windows.Controls.Border]::new()
            $pill.CornerRadius = [System.Windows.CornerRadius]::new(11); $pill.Padding = [System.Windows.Thickness]::new(10, 2, 10, 2)
            $pill.Margin = [System.Windows.Thickness]::new(10, 0, 0, 0); $pill.VerticalAlignment = [System.Windows.VerticalAlignment]::Top
            $b = & $pillBrush $g.Pill.Color
            if ($null -ne $b) { $pill.Background = $b }
            # White on every pill (review P6 round 2, nit 1: both branches were the same).
            $pillText.Foreground = [System.Windows.Media.Brushes]::White
            $pill.Child = $pillText
            [System.Windows.Controls.Grid]::SetColumn($pill, 2)
            [void]$row.Children.Add($chev); [void]$row.Children.Add($mid); [void]$row.Children.Add($pill)
            $header.Content = $row
            $items = [System.Windows.Controls.Primitives.UniformGrid]::new()
            $items.Columns = 2; $items.Visibility = [System.Windows.Visibility]::Collapsed; $items.Margin = [System.Windows.Thickness]::new(22, 0, 0, 10)
            foreach ($it in @($g.Item)) {
                $t = [System.Windows.Controls.TextBlock]::new()
                $t.Text = $it.Text; $t.FontSize = 12; $t.Margin = [System.Windows.Thickness]::new(0, 2, 12, 2); $t.TextWrapping = [System.Windows.TextWrapping]::Wrap
                if ($it.Protected) { $t.FontStyle = [System.Windows.FontStyles]::Italic; if ($null -ne $secondary) { $t.Foreground = $secondary } }
                [void]$items.Children.Add($t)
            }
            # One click opens the items, the next closes them. The closure holds the two elements, so it calls no function.
            $toggle = {
                if ($items.Visibility -eq [System.Windows.Visibility]::Visible) { $items.Visibility = [System.Windows.Visibility]::Collapsed; $chev.Text = [string][char]0x25B8 }
                else { $items.Visibility = [System.Windows.Visibility]::Visible; $chev.Text = [string][char]0x25BE }
            }.GetNewClosure()
            $header.Add_Click($toggle)
            [void]$block.Children.Add($header); [void]$block.Children.Add($items)
            [void]$groupHost.Children.Add($block)
        }
    }
    $overlay.Visibility = [System.Windows.Visibility]::Visible
}

function Invoke-ChangesPanelOpen {
    <# "Show all N items" opens every group; "Show fewer" closes them. #>
    [CmdletBinding(SupportsShouldProcess)]
    param([bool] $Open)
    if (-not $PSCmdlet.ShouldProcess('the groups of the panel', 'open or close')) { return }
    $groupHost = Get-SimRigViewElement -Name 'PanelGroups'
    if ($null -eq $groupHost) { return }
    foreach ($block in @($groupHost.Children)) {
        if ($block.Children.Count -lt 2) { continue }
        $items = $block.Children[1]
        $items.Visibility = if ($Open) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed }
        $chev = $block.Children[0].Content.Children[0]
        $chev.Text = if ($Open) { [string][char]0x25BE } else { [string][char]0x25B8 }
    }
}

function Show-MainClock {
    <# The race time on the ring, once a second. Only the centre text changes. #>
    [CmdletBinding()]
    param([Parameter(Mandatory)] [int] $Seconds)
    $e = Get-SimRigViewElement -Name 'TxtRingCenter'
    if ($null -eq $e) { return }
    $clock = if ($Seconds -ge 3600) { '{0}:{1:00}:{2:00}' -f [int][Math]::Floor($Seconds / 3600), [int][Math]::Floor(($Seconds % 3600) / 60), ($Seconds % 60) }
    else { '{0:00}:{1:00}' -f [int][Math]::Floor($Seconds / 60), ($Seconds % 60) }
    $e.Text = $clock
}

function Show-DetailsOverlay {
    <# Opens the details (the check list, the session list and the timeline) over the main screen, or closes it. #>
    [CmdletBinding()]
    param([bool] $Visible = $true)
    $o = Get-SimRigViewElement -Name 'DetailsOverlay'
    if ($null -eq $o) { return }
    $o.Visibility = $(if ($Visible) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed })
    if ($Visible -and (Test-Path variable:script:SimRigStrings) -and $null -ne $script:SimRigStrings) {
        $t = Get-SimRigViewElement -Name 'TxtDetailsTitle'
        if ($null -ne $t) { $t.Text = [string]$script:SimRigStrings['Main_Details_Title'] }
        $c = Get-SimRigViewElement -Name 'BtnDetailsClose'
        if ($null -ne $c) { $c.Content = [string]$script:SimRigStrings['Main_Details_Close'] }
    }
}

function Invoke-MainScreenRefresh {
    <# Shows the main screen again for the last mode, after a fact changed (the logs reached the share). #>
    [CmdletBinding()]
    param()
    if ($script:MainLastMode) { Invoke-MainScreenUpdate -Mode ([string]$script:MainLastMode) }
}

function Invoke-MainScreenUpdate {
    <#
        .SYNOPSIS
        Works out the state of the main screen from a button mode and the facts that the controller left, and shows it.
        Called by Show-ButtonSet, so each place that sets the buttons sets the screen too. It never throws: the main
        screen is a view, and a fault in it must not stop a restore.
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)] [string] $Mode)
    $script:MainLastMode = $Mode
    try {
        if ($null -eq (Get-SimRigViewElement -Name 'BtnMain')) { return }
        if (-not (Test-Path variable:script:SimRigStrings) -or $null -eq $script:SimRigStrings) { return }
        $unfinished = ($script:MainFacts.ContainsKey('Unfinished') -and $script:MainFacts['Unfinished'] -eq $true)
        $state = Get-MainScreenState -Mode $Mode -BusyKind $script:MainBusyKind -Unfinished $unfinished
        $screen = Get-SimRigMainScreen -State $state -Text $script:SimRigStrings -Facts $script:MainFacts
        Show-MainScreen -Screen $screen
        # An open panel follows the state (review P6 notes): it keeps no old phase.
        if ($null -ne (Get-Command -Name Update-ChangesPanel -ErrorAction SilentlyContinue)) { Update-ChangesPanel }
    }
    catch { Write-Verbose ('Invoke-MainScreenUpdate: {0}' -f $_.Exception.Message) }
}

function Get-ButtonModeAccent {
    <#
        .SYNOPSIS
        The one button that carries the accent in this mode, or '' for none. Pure,
        so the rule is testable without a window.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('Preflight', 'NotReady', 'NotReadyGpu', 'Busy', 'Watching', 'Restored', 'RestoredRed', 'Pushed', 'QuietAgain')]
        [string] $Mode
    )

    return [string]$script:ButtonModeAccentMap[$Mode]
}

function Get-TuningConfirmMessage {
    <#
        .SYNOPSIS
        The second-confirmation dialog's title and body, composed from the facts
        Get-TuningConfirmView returns and the text in SimRig.Strings.ps1
        (A-FIX-02, G-19).

        .DESCRIPTION
        Every sentence comes from a string key, so the app can be translated by
        replacing one file. The restart sentence appears only when the plan holds
        an item that needs one: a warning that is always shown stops being read,
        and the whole point of asking twice is that the second ask says something
        the first one did not.

        Touches no UI element, so it can be tested on Linux.

        Push 2 of the unit tune, step 7b: the second ask lists only the ticked items, one line each
        with the value now and the new value (texts 3 or 4, then text 5 for each), then text 33 when
        HAGS is ticked, text 8 when an item needs a restart, texts 9 or 10 for the items with an
        accepted value, text 6, and text 7 when GPU steering is ticked (the rig only). PlanName is the
        name of the active power plan (the reading of powercfg), for text 28.

        .OUTPUTS
        [pscustomobject] Title, Text.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param([Parameter(Mandatory)] $View, [AllowNull()] [string] $PlanName)

    $lines = [System.Collections.Generic.List[string]]::new()
    if ([int]$View.ChangeCount -eq 1) { $lines.Add((Get-SimRigString -Key 'Tuning_ConfirmOne')) }
    else { $lines.Add(((Get-SimRigString -Key 'Tuning_ConfirmMany') -f [int]$View.ChangeCount)) }
    foreach ($item in @($View.ChangeItem)) {
        $lines.Add(((Get-SimRigString -Key 'Tuning_ConfirmItem') -f [string]$item.Name,
                (Get-TuningValueText -Id ([string]$item.Id) -Value $item.Now -PlanName $PlanName),
                (Get-TuningValueText -Id ([string]$item.Id) -Value $item.Target)))
    }

    $parts = [System.Collections.Generic.List[string]]::new()
    if ($View.HagsTicked) { $parts.Add((Get-SimRigString -Key 'Tuning_DetailHags')) }
    if ($View.RestartNeeded) {
        $parts.Add((Get-SimRigString -Key 'Tuning_ConfirmRestart') -f (@($View.RestartName) -join ', '))
    }
    if ([int]$View.SkipCount -eq 1) {
        $parts.Add((Get-SimRigString -Key 'Tuning_ConfirmSkipOne'))
    }
    elseif ([int]$View.SkipCount -gt 1) {
        $parts.Add((Get-SimRigString -Key 'Tuning_ConfirmSkipMany') -f [int]$View.SkipCount)
    }
    $parts.Add((Get-SimRigString -Key 'Tuning_ConfirmUndo'))
    if ($View.SteeringTicked) { $parts.Add((Get-SimRigString -Key 'Tuning_ConfirmNoUndoSteering')) }
    $lines.Add('')
    $lines.Add(($parts -join ' '))

    return [pscustomobject]@{
        Title = (Get-SimRigString -Key 'Tuning_ConfirmTitle')
        Text  = ($lines -join "`n")
    }
}

function Get-TuningValueText {
    <#
        .SYNOPSIS
        Push 2 of the unit tune, step 7b, text 28: a tuning value in words, with the number beside
        the word so that a person can compare it with the registry. MPO (OverlayTestMode): not set
        is on, 5 is off. HAGS (HwSchMode): not set is "Windows decides", 1 is off, 2 is on. The power
        plan: "{name} ({GUID})", with the name of the plan that powercfg reads for the value now, and
        "Windows Balanced" for its GUID. Each other value is shown as it is. Pure.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory)] [string] $Id, [AllowNull()] $Value, [AllowNull()] [string] $PlanName)

    $text = if ($null -eq $Value) { $null } else { [string]$Value }
    switch ($Id) {
        'Mpo' {
            if ($null -eq $text) { return (Get-SimRigString -Key 'Tuning_ValueMpoNotSet') }
            if ($text -eq '5') { return ((Get-SimRigString -Key 'Tuning_ValueOff') -f $text) }
        }
        'Hags' {
            if ($null -eq $text) { return (Get-SimRigString -Key 'Tuning_ValueHagsNotSet') }
            if ($text -eq '1') { return ((Get-SimRigString -Key 'Tuning_ValueOff') -f $text) }
            if ($text -eq '2') { return ((Get-SimRigString -Key 'Tuning_ValueOn') -f $text) }
        }
        'PowerPlan' {
            if ($null -eq $text) { return 'not set' }
            if (-not [string]::IsNullOrWhiteSpace($PlanName)) { return ((Get-SimRigString -Key 'Tuning_ValuePlan') -f $PlanName, $text) }
            if ($text -eq '381b4222-f694-41f0-9685-ff5bb260df2e') { return ((Get-SimRigString -Key 'Tuning_ValuePlan') -f (Get-SimRigString -Key 'Tuning_PlanBalanced'), $text) }
        }
    }
    if ($null -eq $text) { return 'not set' }
    return $text
}

function Get-TuningTickRow {
    <#
        .SYNOPSIS
        Push 2 of the unit tune, step 7b, the first ask (design section 4, texts 26 to 33, the Cowork
        note of the layout of 7b, point 1): one row for each item of the offer. An item with Offer
        Write has a tick box (CanTick), the value now and the new value (text 27), and the text of
        its item: MPO text 31, HAGS text 33, the power plan text 32 on a supported PC. On the rig the
        power plan and GPU steering keep the fixed text of $script:TuningItems, because the rig
        writes the values of known-good.psd1 there and text 32 names one case of a supported PC.
        An item with Offer NoChange has no tick box and text 30. No row is ticked. Pure.
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [AllowNull()] [AllowEmptyCollection()] [object[]] $Offer,
        [AllowNull()] [string] $State,
        [AllowNull()] [string] $PlanName
    )

    $fixed = @{}
    foreach ($info in @($script:TuningItems)) { $fixed[[string]$info.Id] = [string]$info.Detail }
    $rows = foreach ($item in @(@($Offer) | Where-Object { $null -ne $_ })) {
        $id = [string]$item.Id
        $now = Get-TuningValueText -Id $id -Value $item.Now -PlanName $PlanName
        if ([string](Get-KnownGoodField -Entry $item -Name 'Offer') -eq 'Write') {
            $detail = switch ($id) {
                'Mpo' { Get-SimRigString -Key 'Tuning_DetailMpo' }
                'Hags' { Get-SimRigString -Key 'Tuning_DetailHags' }
                'PowerPlan' { if ($State -eq 'Rig') { $fixed['PowerPlan'] } else { Get-SimRigString -Key 'Tuning_DetailPlan' } }
                default { $fixed[$id] }
            }
            [pscustomobject]@{
                Id = $id; Name = [string]$item.Name; CanTick = $true
                Value = ((Get-SimRigString -Key 'Tuning_TickValue') -f $now, (Get-TuningValueText -Id $id -Value $item.Target))
                Detail = [string]$detail
            }
        }
        else {
            [pscustomobject]@{
                Id = $id; Name = [string]$item.Name; CanTick = $false; Value = $now
                Detail = ((Get-SimRigString -Key 'Tuning_NoChange') -f $now)
            }
        }
    }
    return , @($rows)
}

function Show-TuningConfirm {
    <#
        .SYNOPSIS
        Shows or hides the second-confirmation dialog for Apply tuning
        (flag 7). It writes -Title and -Text into the dialog when they are
        given (text 23 names the title of the Fix GPU ask), and sets its
        visibility.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [bool]$Visible,

        # The controller composes these from Get-TuningConfirmView and
        # SimRig.Strings.ps1. Left out, the dialog keeps whatever it last said -
        # which is what a Hide call wants.
        [AllowNull()] [string]$Title,
        [AllowNull()] [string]$Text,

        # Push 2 of the unit tune, step 7b: the rows of the first ask (Get-TuningTickRow). With
        # rows, the dialog shows the tick list and Apply is not active until a box is ticked. With
        # none (the second ask, the Fix GPU ask, a hide), the list is empty and Apply is active.
        [AllowNull()] [AllowEmptyCollection()] [object[]]$TickRow
    )

    # The tick list and the rule of Apply first: they need no WPF type when there is no row, so the
    # rule is testable without a window.
    $list = Get-SimRigViewElement -Name 'TuningTickList'
    $apply = Get-SimRigViewElement -Name 'BtnTuningConfirmApply'
    $rows = @(@($TickRow) | Where-Object { $null -ne $_ })
    if ($null -ne $list) {
        $list.Children.Clear()
        foreach ($row in $rows) {
            $panel = [System.Windows.Controls.StackPanel]::new()
            $panel.Margin = [System.Windows.Thickness]::new(0, 8, 0, 0)
            if ($row.CanTick) {
                $box = [System.Windows.Controls.CheckBox]::new()
                $box.Content = [string]$row.Name
                $box.Tag = [string]$row.Id
                $box.IsChecked = $false
                [System.Windows.Automation.AutomationProperties]::SetName($box, [string]$row.Name)
                $box.Add_Click({ Invoke-TuningTickApply })
                [void]$panel.Children.Add($box)
            }
            else {
                $name = [System.Windows.Controls.TextBlock]::new()
                $name.Text = [string]$row.Name
                $name.FontWeight = [System.Windows.FontWeights]::SemiBold
                [void]$panel.Children.Add($name)
            }
            foreach ($line in @([string]$row.Value, [string]$row.Detail)) {
                $block = [System.Windows.Controls.TextBlock]::new()
                $block.Text = $line
                $block.TextWrapping = [System.Windows.TextWrapping]::Wrap
                $block.Margin = [System.Windows.Thickness]::new(24, 2, 0, 0)
                [void]$panel.Children.Add($block)
            }
            [void]$list.Children.Add($panel)
        }
        $list.Visibility = if ($rows.Count -gt 0) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed }
    }
    if ($null -ne $apply) { $apply.IsEnabled = ($rows.Count -eq 0) }

    $dialog = Get-SimRigViewElement -Name 'TuningConfirmDialog'
    if ($null -eq $dialog) {
        return
    }

    if ($PSBoundParameters.ContainsKey('Title') -and -not [string]::IsNullOrWhiteSpace($Title)) {
        $titleBlock = Get-SimRigViewElement -Name 'TuningConfirmTitle'
        if ($null -ne $titleBlock) { $titleBlock.Text = $Title }
    }
    if ($PSBoundParameters.ContainsKey('Text') -and -not [string]::IsNullOrWhiteSpace($Text)) {
        $textBlock = Get-SimRigViewElement -Name 'TuningConfirmText'
        if ($null -ne $textBlock) { $textBlock.Text = $Text }
    }

    $dialog.Visibility = if ($Visible) {
        [System.Windows.Visibility]::Visible
    }
    else {
        [System.Windows.Visibility]::Collapsed
    }
}

function Get-TuningTickedId {
    <#
        .SYNOPSIS
        Push 2 of the unit tune, step 7b: the ids of the boxes of the tick list that are ticked, in
        the order of the list.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param()
    $list = Get-SimRigViewElement -Name 'TuningTickList'
    if ($null -eq $list) { return , @() }
    $ids = foreach ($panel in @($list.Children)) {
        foreach ($child in @($panel.Children)) {
            if ($child -is [System.Windows.Controls.CheckBox] -and $child.IsChecked -eq $true) { [string]$child.Tag }
        }
    }
    return , @($ids)
}

function Invoke-TuningTickApply {
    <#
        .SYNOPSIS
        Push 2 of the unit tune, step 7b (the Cowork note of the layout, point 2): Apply of the first
        ask is active only while at least one box is ticked.
    #>
    [CmdletBinding()]
    param()
    $apply = Get-SimRigViewElement -Name 'BtnTuningConfirmApply'
    # Assign, then wrap: the function returns the comma form.
    $ids = Get-TuningTickedId
    if ($null -ne $apply) { $apply.IsEnabled = (@($ids).Count -gt 0) }
}

function Show-TuningButtonSet {
    <#
        .SYNOPSIS
        Shows or hides the Apply tuning and Undo tuning buttons. Kept
        apart from Show-ButtonSet: the tuning buttons are not part of
        the five-step pipeline's button modes.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [bool]$CanApply,

        [Parameter(Mandatory)]
        [bool]$CanUndo
    )

    $applyButton = Get-SimRigViewElement -Name 'BtnApplyTuning'
    if ($null -ne $applyButton) {
        $applyButton.Visibility = if ($CanApply) {
            [System.Windows.Visibility]::Visible
        }
        else {
            [System.Windows.Visibility]::Collapsed
        }
    }

    $undoButton = Get-SimRigViewElement -Name 'BtnUndoTuning'
    if ($null -ne $undoButton) {
        $undoButton.Visibility = if ($CanUndo) {
            [System.Windows.Visibility]::Visible
        }
        else {
            [System.Windows.Visibility]::Collapsed
        }
    }
}

function Invoke-OnUiThread {
    <#
        .SYNOPSIS
        Runs the given scriptblock on the window's UI thread via
        Dispatcher.Invoke. Used by timer callbacks (e.g. the 15 s watch
        poll) that run off the UI thread.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [scriptblock]$Action
    )

    $window = Get-SimRigViewElement -Name 'TxtTitle'
    if ($null -eq $window -or $null -eq $window.Dispatcher) {
        Write-Verbose 'Invoke-OnUiThread: no dispatcher available, running inline.'
        & $Action
        return
    }

    $window.Dispatcher.Invoke($Action)
}

function Initialize-ScreenText {
    <#
        .SYNOPSIS
        Sets every static label and button caption on the v4.2 screens
        from SimRig.Strings.ps1 (requirement G-19). Called once by
        Initialize-ConsoleView. Every value here comes from
        Get-SimRigString - never a literal - which is what the strings
        test in tests/Screens.Tests.ps1 checks.
    #>
    [CmdletBinding()]
    param()

    foreach ($elementName in $script:V42StaticTextMap.Keys) {
        $element = Get-SimRigViewElement -Name $elementName
        if ($null -ne $element) {
            $element.Text = Get-SimRigString -Key $script:V42StaticTextMap[$elementName]
        }
    }

    # Push 2 of the unit tune, step 9 (the Cowork answer to the texts of push 2, answer 6): on the rig,
    # where Apply tuning also writes GPU steering, text 1 has text 7 as a second sentence.
    $changesBody = Get-SimRigViewElement -Name 'TxtFirstRunChangesBody'
    if ($null -ne $changesBody -and (Get-SimRigTuningAllowed)) {
        $changesBody.Text = (Get-SimRigString -Key 'FirstRun_ChangesBody') + ' ' + (Get-SimRigString -Key 'Tuning_ConfirmNoUndoSteering')
    }

    foreach ($controlName in $script:V42AutomationOnlyMap.Keys) {
        $control = Get-SimRigViewElement -Name $controlName
        if ($null -eq $control) {
            continue
        }
        $name = Get-SimRigString -Key $script:V42AutomationOnlyMap[$controlName]
        [System.Windows.Automation.AutomationProperties]::SetName($control, $name)
    }

    foreach ($buttonName in $script:V42ButtonTextMap.Keys) {
        $button = Get-SimRigViewElement -Name $buttonName
        if ($null -eq $button) {
            continue
        }
        $text = Get-SimRigString -Key $script:V42ButtonTextMap[$buttonName]
        $button.Content = $text
        [System.Windows.Automation.AutomationProperties]::SetName($button, $text)
    }
}

function Hide-V42Screen {
    <#
        .SYNOPSIS
        Collapses all six v4.2 screens, so the main screen is what shows.

        .DESCRIPTION
        Show-Screen shows one of the six and hides the other five. There was no way to
        hide all six: the first-run card's Continue button asked Show-Screen for
        'ScreenMain', which is not in its ValidateSet, so the call threw and the card
        stayed on screen.

        This is the way off. The six screens are reached from the More menu and from the first run (beta.2 P6b, item C1),
        and each has a Back button that comes here through Show-Screen -Name ScreenHome.
    #>
    [CmdletBinding()]
    param()

    foreach ($screenName in $script:ScreenNames) {
        $screen = Get-SimRigViewElement -Name $screenName
        if ($null -eq $screen) { continue }
        $screen.Visibility = [System.Windows.Visibility]::Collapsed
    }
}

function Show-Screen {
    <#
        .SYNOPSIS
        Shows one named v4.2 screen and collapses every other one.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('ScreenHome', 'ScreenFirstRun', 'ScreenMyPc', 'ScreenGaps', 'ScreenScore', 'ScreenShare', 'ScreenAbout')]
        [string]$Name
    )

    # ScreenHome is no screen: it shows the main screen, so each of the six has a way back (review P6b, item C1).
    if ($Name -eq 'ScreenHome') { Hide-V42Screen; return }

    foreach ($screenName in $script:ScreenNames) {
        $screen = Get-SimRigViewElement -Name $screenName
        if ($null -eq $screen) {
            continue
        }
        $screen.Visibility = if ($screenName -eq $Name) {
            [System.Windows.Visibility]::Visible
        }
        else {
            [System.Windows.Visibility]::Collapsed
        }
    }
}

function Show-UninstallDialog {
    <#
        .SYNOPSIS
        Shows or hides the uninstall confirmation dialog.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [bool]$Visible
    )

    $dialog = Get-SimRigViewElement -Name 'UninstallDialog'
    if ($null -eq $dialog) {
        return
    }
    $dialog.Visibility = if ($Visible) {
        [System.Windows.Visibility]::Visible
    }
    else {
        [System.Windows.Visibility]::Collapsed
    }
}

function Show-FirstRunSessionPath {
    <#
        .SYNOPSIS
        Sets the default session folder path shown on the First run screen.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Path
    )

    $element = Get-SimRigViewElement -Name 'TxtFirstRunSessionPath'
    if ($null -ne $element) {
        $element.Text = $Path
    }
}

function Show-MyPcCard {
    <#
        .SYNOPSIS
        Replaces one My PC card's rows (Cpu, Gpu, Display, Iracing,
        Peripherals). Rows are the same Name/Detail/Value/Source/Verdict
        shape ConvertTo-PreflightViewRow produces.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('Cpu', 'Gpu', 'Display', 'Iracing', 'Peripherals')]
        [string]$Card,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]]$Row
    )

    $elementNames = @{
        Cpu         = 'MyPcCpuCard'
        Gpu         = 'MyPcGpuCard'
        Display     = 'MyPcDisplayCard'
        Iracing     = 'MyPcIracingCard'
        Peripherals = 'MyPcPeripheralsCard'
    }

    $element = Get-SimRigViewElement -Name $elementNames[$Card]
    if ($null -ne $element) {
        $element.ItemsSource = @($Row)
    }
}

function Show-ToolsList {
    <#
        .SYNOPSIS
        Replaces the Tools card rows. Each row carries Name, Detail
        (what the tool gives), Value (installed/missing/too old plus
        version), InstallLabel and InstallAutomationName for the row's
        Install button, and Source (the winget id, tagged on the button).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]]$Row
    )

    $element = Get-SimRigViewElement -Name 'ToolsList'
    if ($null -ne $element) {
        $element.ItemsSource = @($Row)
    }
}

function Show-GapsList {
    <#
        .SYNOPSIS
        Replaces the Gaps table rows (Rule, Found, Expected, Evidence,
        Fix), already filtered by severity by the caller.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]]$Row
    )

    $element = Get-SimRigViewElement -Name 'GapsList'
    if ($null -ne $element) {
        $element.ItemsSource = @($Row)
    }
}

function Show-ScoreCard {
    <#
        .SYNOPSIS
        Replaces the Before or After stutter-score rows.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('Before', 'After')]
        [string]$Side,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]]$Row
    )

    $elementName = if ($Side -eq 'Before') { 'ScoreBeforeCard' } else { 'ScoreAfterCard' }
    $element = Get-SimRigViewElement -Name $elementName
    if ($null -ne $element) {
        $element.ItemsSource = @($Row)
    }
}

function Show-SharePreview {
    <#
        .SYNOPSIS
        Sets the exact anonymized JSON text shown on the Share screen
        before anything is saved or opened.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Json
    )

    $element = Get-SimRigViewElement -Name 'TxtSharePreview'
    if ($null -ne $element) {
        $element.Text = $Json
    }
}

function Show-AboutInfo {
    <#
        .SYNOPSIS
        Sets the About screen's version, commit, file hash and update
        check status line.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Version,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Commit,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Hash,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$UpdateStatus
    )

    $versionElement = Get-SimRigViewElement -Name 'TxtAboutVersion'
    if ($null -ne $versionElement) { $versionElement.Text = $Version }

    $commitElement = Get-SimRigViewElement -Name 'TxtAboutCommit'
    if ($null -ne $commitElement) { $commitElement.Text = $Commit }

    $hashElement = Get-SimRigViewElement -Name 'TxtAboutHash'
    if ($null -ne $hashElement) { $hashElement.Text = $Hash }

    $updateElement = Get-SimRigViewElement -Name 'TxtAboutUpdateStatus'
    if ($null -ne $updateElement) { $updateElement.Text = $UpdateStatus }
}

function Show-AboutInfoUpdateStatus {
    <#
        .SYNOPSIS
        Sets the About screen's update line on its own.

        .DESCRIPTION
        The check writes this line twice - 'Checking for updates...' and then the
        answer - and it must not redraw the version, commit and hash to do it.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Text
    )

    $updateElement = Get-SimRigViewElement -Name 'TxtAboutUpdateStatus'
    if ($null -ne $updateElement) { $updateElement.Text = $Text }
}

function Show-SessionSizeWarn {
    <#
        .SYNOPSIS
        Shows or hides the My PC screen's over-5-GB session folder
        warning, with its text.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [bool]$Visible,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$Text
    )

    $textElement = Get-SimRigViewElement -Name 'TxtMyPcSessionSizeWarn'
    if ($null -ne $textElement) { $textElement.Text = $Text }

    $banner = Get-SimRigViewElement -Name 'MyPcSessionSizeWarn'
    if ($null -eq $banner) {
        return
    }
    $banner.Visibility = if ($Visible) {
        [System.Windows.Visibility]::Visible
    }
    else {
        [System.Windows.Visibility]::Collapsed
    }
}
