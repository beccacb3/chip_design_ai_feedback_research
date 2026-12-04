`timescale 1ns/1ps

module tb_REQ_PIXEL_OUTPUT_BLANKING;
    // DUT interface signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;
    
    // Testbench control signals
    integer hc_count;
    integer vc_count;
    integer frame_count;
    integer check_count;
    integer blanking_checks;
    integer visible_checks;
    
    // VGA timing parameters (640x480 @ 60Hz)
    localparam HC_TOTAL = 800;
    localparam VC_TOTAL = 525;
    localparam HC_VISIBLE = 640;
    localparam VC_VISIBLE = 480;
    localparam HC_SYNC_START = 656;
    localparam HC_SYNC_END = 752;
    localparam VC_SYNC_START = 490;
    localparam VC_SYNC_END = 492;
    
    // DUT instantiation
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .SW(SW),
        .pixel(pixel),
        .read_data(read_data),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );
    
    // Clock generation: 50MHz => 20ns period
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50;
    
    // Task to check RGB outputs during blanking
    task check_blanking_rgb;
        input [31:0] hc_pos;
        input [31:0] vc_pos;
        begin
            if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs not zero during blanking at hc=%0d vc=%0d: R=%0h G=%0h B=%0h", 
                       hc_pos, vc_pos, VGA_R, VGA_G, VGA_B);
            end
            blanking_checks = blanking_checks + 1;
        end
    endtask
    
    // Task to check RGB outputs during visible region
    task check_visible_rgb;
        input [31:0] hc_pos;
        input [31:0] vc_pos;
        begin
            // During visible region, outputs should not all be zero (test pattern)
            if (VGA_R === 4'h0 && VGA_G === 4'h0 && VGA_B === 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] All RGB outputs zero during visible region at hc=%0d vc=%0d", 
                       hc_pos, vc_pos);
            end
            visible_checks = visible_checks + 1;
        end
    endtask
    
    // Task to wait for a specific vertical position
    task wait_for_vc;
        input [31:0] target_vc;
        begin
            // Wait until we reach the target vertical position
            while (vc_count != target_vc) begin
                @(posedge clk_50);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 9'h000;
        pixel = 3'b000;
        read_data = 3'b000;
        hc_count = 0;
        vc_count = 0;
        frame_count = 0;
        check_count = 0;
        blanking_checks = 0;
        visible_checks = 0;
        
        // Reset sequence
        #20;
        reset_n = 1;
        #20;
        
        // Wait for first complete frame to synchronize
        $display("Waiting for frame synchronization...");
        wait_for_frame_sync();
        
        // Test 1: Horizontal blanking period (after visible region, before sync)
        $display("Testing horizontal blanking period...");
        test_horizontal_blanking();
        
        // Test 2: Vertical blanking period
        $display("Testing vertical blanking period...");
        test_vertical_blanking();
        
        // Test 3: Visible region - check that pattern is not all zeros
        $display("Testing visible region pattern...");
        test_visible_pattern();
        
        // Test 4: Blanking during sync pulses
        $display("Testing sync pulse blanking...");
        test_sync_blanking();
        
        // All tests passed
        $display("PASS: [REQ_PIXEL_OUTPUT_BLANKING]");
        $display("Total checks performed: %0d (blanking: %0d, visible: %0d)", 
                 blanking_checks + visible_checks, blanking_checks, visible_checks);
        $finish;
    end
    
    // Task to wait for frame synchronization
    task wait_for_frame_sync;
        begin
            // Wait for vertical sync to go high (end of sync pulse)
            @(posedge VGA_VS);
            // Wait for a few lines to ensure we're in a stable state
            repeat(10) @(posedge clk_50);
            // Reset our counters to track position
            hc_count = 0;
            vc_count = 0;
        end
    endtask
    
    // Task to test horizontal blanking
    task test_horizontal_blanking;
        integer i;
        begin
            // Wait for start of visible region (vc=0, hc=0)
            wait_for_vc(0);
            
            // Sample during horizontal blanking (after visible region, before sync)
            // We'll track through the entire line
            for (i = 0; i < HC_TOTAL; i++) begin
                @(posedge clk_50);
                hc_count = (hc_count + 1) % HC_TOTAL;
                
                // Check horizontal blanking (hc >= 640)
                if (hc_count >= HC_VISIBLE) begin
                    check_blanking_rgb(hc_count, vc_count);
                end
            end
        end
    endtask
    
    // Task to test vertical blanking
    task test_vertical_blanking;
        integer i;
        integer j;
        begin
            // Wait for vertical blanking period (vc >= 480)
            wait_for_vc(VC_VISIBLE);
            
            // Sample during vertical blanking for several lines
            for (i = 0; i < 20; i++) begin
                for (j = 0; j < HC_TOTAL; j++) begin
                    @(posedge clk_50);
                    hc_count = (hc_count + 1) % HC_TOTAL;
                    if (hc_count == 0) begin
                        vc_count = (vc_count + 1) % VC_TOTAL;
                    end
                    
                    // All positions in vertical blanking should have zero RGB
                    check_blanking_rgb(hc_count, vc_count);
                end
            end
        end
    endtask
    
    // Task to test visible region pattern
    task test_visible_pattern;
        integer i;
        integer j;
        begin
            // Wait for start of visible region (vc=0)
            wait_for_vc(0);
            
            // Sample during visible region for a few lines
            for (i = 0; i < 5; i++) begin
                for (j = 0; j < HC_VISIBLE; j++) begin
                    @(posedge clk_50);
                    hc_count = (hc_count + 1) % HC_TOTAL;
                    if (hc_count == 0) begin
                        vc_count = (vc_count + 1) % VC_TOTAL;
                    end
                    
                    // Check that we're in visible region and pattern is not all zeros
                    if (hc_count < HC_VISIBLE && vc_count < VC_VISIBLE) begin
                        check_visible_rgb(hc_count, vc_count);
                    end
                end
            end
        end
    endtask
    
    // Task to test blanking during sync pulses
    task test_sync_blanking;
        integer i;
        begin
            // Wait for horizontal sync pulse
            wait_for_hsync();
            
            // Sample during horizontal sync pulse
            for (i = 0; i < (HC_SYNC_END - HC_SYNC_START); i++) begin
                @(posedge clk_50);
                hc_count = (hc_count + 1) % HC_TOTAL;
                if (hc_count == 0) begin
                    vc_count = (vc_count + 1) % VC_TOTAL;
                end
                check_blanking_rgb(hc_count, vc_count);
            end
            
            // Wait for vertical sync pulse
            wait_for_vsync();
            
            // Sample during vertical sync pulse
            for (i = 0; i < (VC_SYNC_END - VC_SYNC_START); i++) begin
                for (int j = 0; j < HC_TOTAL; j++) begin
                    @(posedge clk_50);
                    hc_count = (hc_count + 1) % HC_TOTAL;
                    if (hc_count == 0) begin
                        vc_count = (vc_count + 1) % VC_TOTAL;
                    end
                    check_blanking_rgb(hc_count, vc_count);
                end
            end
        end
    endtask
    
    // Task to wait for horizontal sync pulse
    task wait_for_hsync;
        begin
            // Wait until we're in the horizontal sync region
            while (!(hc_count >= HC_SYNC_START && hc_count < HC_SYNC_END)) begin
                @(posedge clk_50);
                hc_count = (hc_count + 1) % HC_TOTAL;
                if (hc_count == 0) begin
                    vc_count = (vc_count + 1) % VC_TOTAL;
                end
            end
        end
    endtask
    
    // Task to wait for vertical sync pulse
    task wait_for_vsync;
        begin
            // Wait until we're in the vertical sync region
            while (!(vc_count >= VC_SYNC_START && vc_count < VC_SYNC_END)) begin
                @(posedge clk_50);
                hc_count = (hc_count + 1) % HC_TOTAL;
                if (hc_count == 0) begin
                    vc_count = (vc_count + 1) % VC_TOTAL;
                end
            end
        end
    endtask
    
    // Monitor for unexpected blanking violations
    always @(posedge clk_50) begin
        if (reset_n) begin
            // Update position counters
            hc_count = (hc_count + 1) % HC_TOTAL;
            if (hc_count == 0) begin
                vc_count = (vc_count + 1) % VC_TOTAL;
            end
            
            // Check blanking periods
            if (hc_count >= HC_VISIBLE || vc_count >= VC_VISIBLE) begin
                if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                    $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs not zero during blanking at time %0t (hc=%0d vc=%0d)", 
                           $time, hc_count, vc_count);
                end
            end
        end
    end
    
    // Timeout watchdog (extended for VGA frame timing)
    initial begin
        #10000000;  // 10ms timeout
        $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Test timeout - simulation did not complete");
    end

endmodule
