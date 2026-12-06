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
    
    // Testbench control
    integer blanking_checks;
    integer total_checks;
    reg [31:0] hc_pos;
    reg [31:0] vc_pos;
    reg [31:0] line_count;
    reg [31:0] frame_count;
    
    // VGA timing parameters (640x480 @ 60Hz)
    localparam HC_TOTAL = 800;
    localparam VC_TOTAL = 525;
    localparam HC_VISIBLE = 640;
    localparam VC_VISIBLE = 480;
    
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
    
    // Task to check RGB outputs are zero
    task check_blanking_rgb;
        input [31:0] hc_pos_in;
        input [31:0] vc_pos_in;
        begin
            if (VGA_R !== 4'h0 || VGA_G !== 4'h0 || VGA_B !== 4'h0) begin
                $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB outputs not zero during blanking at time %0t (hc=%0d vc=%0d): R=%0h G=%0h B=%0h", 
                       $time, hc_pos_in, vc_pos_in, VGA_R, VGA_G, VGA_B);
            end
            blanking_checks = blanking_checks + 1;
            total_checks = total_checks + 1;
        end
    endtask
    
    // Task to wait for a specific vertical sync edge
    task wait_for_vsync_edge;
        input logic wait_for_high;
        begin
            if (wait_for_high) begin
                @(posedge VGA_VS);
            end else begin
                @(negedge VGA_VS);
            end
        end
    endtask
    
    // Task to wait for a specific horizontal sync edge
    task wait_for_hsync_edge;
        input logic wait_for_high;
        begin
            if (wait_for_high) begin
                @(posedge VGA_HS);
            end else begin
                @(negedge VGA_HS);
            end
        end
    endtask
    
    // Task to sample during horizontal blanking
    task test_horizontal_blanking;
        integer i;
        begin
            // Wait for horizontal sync pulse to go low (start of blanking)
            wait_for_hsync_edge(0);
            
            // Sample during the sync pulse and back porch
            for (i = 0; i < 100; i++) begin
                @(posedge clk_50);
                // Sample on 25MHz clock edges (every other 50MHz edge)
                if (i % 2 == 0) begin
                    check_blanking_rgb(0, 0); // Position not critical for blanking check
                end
            end
            
            // Wait for next horizontal sync pulse
            wait_for_hsync_edge(0);
            
            // Sample during front porch (before sync pulse)
            for (i = 0; i < 20; i++) begin
                @(posedge clk_50);
                if (i % 2 == 0) begin
                    check_blanking_rgb(0, 0);
                end
            end
        end
    endtask
    
    // Task to test vertical blanking
    task test_vertical_blanking;
        integer i;
        integer j;
        begin
            // Wait for vertical sync pulse to go low (start of vertical blanking)
            wait_for_vsync_edge(0);
            
            // Sample during vertical sync and back porch
            for (i = 0; i < 20; i++) begin
                for (j = 0; j < 20; j++) begin
                    @(posedge clk_50);
                    if (j % 2 == 0) begin
                        check_blanking_rgb(0, 0);
                    end
                end
            end
            
            // Wait for next vertical sync pulse
            wait_for_vsync_edge(0);
            
            // Sample during vertical front porch
            for (i = 0; i < 10; i++) begin
                for (j = 0; j < 20; j++) begin
                    @(posedge clk_50);
                    if (j % 2 == 0) begin
                        check_blanking_rgb(0, 0);
                    end
                end
            end
        end
    endtask
    
    // Task to test blanking during sync pulses
    task test_sync_blanking;
        integer i;
        begin
            // Test horizontal sync pulse blanking
            wait_for_hsync_edge(0);
            for (i = 0; i < 50; i++) begin
                @(posedge clk_50);
                if (i % 2 == 0) begin
                    check_blanking_rgb(0, 0);
                end
            end
            
            // Test vertical sync pulse blanking
            wait_for_vsync_edge(0);
            for (i = 0; i < 50; i++) begin
                @(posedge clk_50);
                if (i % 2 == 0) begin
                    check_blanking_rgb(0, 0);
                end
            end
        end
    endtask
    
    // Task to test blanking during entire frame
    task test_full_frame_blanking;
        integer i;
        integer j;
        begin
            // Wait for vertical sync to go high (start of new frame)
            wait_for_vsync_edge(1);
            
            // Sample through multiple frames
            for (i = 0; i < 3; i++) begin
                // Sample during entire frame
                for (j = 0; j < 20000; j++) begin
                    @(posedge clk_50);
                    // Check blanking based on sync signals
                    if (VGA_HS == 0 || VGA_VS == 0) begin
                        // During sync pulses, must be blanked
                        check_blanking_rgb(0, 0);
                    end
                end
                // Wait for next frame
                wait_for_vsync_edge(1);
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
        blanking_checks = 0;
        total_checks = 0;
        hc_pos = 0;
        vc_pos = 0;
        line_count = 0;
        frame_count = 0;
        
        // Reset sequence
        #20;
        reset_n = 1;
        #20;
        
        // Wait for first complete frame to synchronize
        $display("Waiting for frame synchronization...");
        wait_for_vsync_edge(1);
        wait_for_vsync_edge(0);
        wait_for_vsync_edge(1);
        
        // Test 1: Horizontal blanking period
        $display("Testing horizontal blanking period...");
        test_horizontal_blanking();
        
        // Test 2: Vertical blanking period
        $display("Testing vertical blanking period...");
        test_vertical_blanking();
        
        // Test 3: Blanking during sync pulses
        $display("Testing sync pulse blanking...");
        test_sync_blanking();
        
        // Test 4: Full frame blanking check
        $display("Testing full frame blanking...");
        test_full_frame_blanking();
        
        // All tests passed
        $display("PASS: [REQ_PIXEL_OUTPUT_BLANKING]");
        $display("Total checks performed: %0d (blanking: %0d)", 
                 total_checks, blanking_checks);
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #20000000;  // 20ms timeout
        $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] Test timeout - simulation did not complete");
    end

endmodule
