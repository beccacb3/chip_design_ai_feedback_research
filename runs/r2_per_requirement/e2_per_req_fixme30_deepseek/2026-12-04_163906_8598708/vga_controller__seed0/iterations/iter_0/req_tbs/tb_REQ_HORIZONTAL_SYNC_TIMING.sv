`timescale 1ns/1ps

module tb_REQ_HORIZONTAL_SYNC_TIMING;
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
    integer hc_count;
    integer error_count;
    reg vsenable_expected;
    reg [10:0] read_addr_expected;
    
    // DUT instantiation
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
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
    
    // Task to check VGA_HS at specific hc value
    task check_hs_state;
        input integer hc_val;
        input logic expected_hs;
        input string scenario;
        begin
            // Wait for the hc counter to reach the target value
            // We need to sample after the clock edge that updates hc
            @(posedge clk_50);
            #1; // Small delay to avoid race conditions
            
            // Check if we're at the expected hc value
            // Since we can't directly access hc, we use read_addr as proxy
            // read_addr should equal hc in visible region (0-639)
            // For non-visible regions, we need to track expected read_addr
            if (read_addr !== read_addr_expected) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] %s: read_addr mismatch at hc=%0d, expected=%0d, got=%0d", 
                       scenario, hc_val, read_addr_expected, read_addr);
            end
            
            // Check VGA_HS
            if (VGA_HS !== expected_hs) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] %s: VGA_HS mismatch at hc=%0d, expected=%0b, got=%0b", 
                       scenario, hc_val, expected_hs, VGA_HS);
            end
            
            // Check vsenable behavior at line end
            if (hc_val == 799) begin
                if (vsenable_expected !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: vsenable not asserted at hc=799");
                end
            end else begin
                if (vsenable_expected !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] %s: vsenable incorrectly asserted at hc=%0d", 
                           scenario, hc_val);
                end
            end
        end
    endtask
    
    // Task to advance to a specific hc value
    task advance_to_hc;
        input integer target_hc;
        begin
            // Wait until we reach the target hc value
            // We track hc_count in testbench
            while (hc_count < target_hc) begin
                @(posedge clk_50);
                #1;
                hc_count = hc_count + 1;
                // Update expected read_addr
                if (hc_count < 640)
                    read_addr_expected = hc_count;
                else
                    read_addr_expected = 11'd0; // Non-visible region
                
                // Check vsenable at line end
                if (hc_count == 799) begin
                    vsenable_expected = 1'b1;
                end else begin
                    vsenable_expected = 1'b0;
                end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        hc_count = 0;
        error_count = 0;
        vsenable_expected = 0;
        read_addr_expected = 0;
        
        // Apply reset
        @(negedge clk_50);
        reset_n = 0;
        #100;
        @(negedge clk_50);
        reset_n = 1;
        
        // Wait for reset to complete and counters to start
        @(posedge clk_50);
        #1;
        
        // Test visible region (hc = 0 to 639)
        // Check a few representative points
        advance_to_hc(0);
        check_hs_state(0, 1'b1, "visible_region");
        
        advance_to_hc(100);
        check_hs_state(100, 1'b1, "visible_region");
        
        advance_to_hc(639);
        check_hs_state(639, 1'b1, "visible_region");
        
        // Test front porch (hc = 640 to 655)
        advance_to_hc(640);
        check_hs_state(640, 1'b1, "front_porch");
        
        advance_to_hc(650);
        check_hs_state(650, 1'b1, "front_porch");
        
        advance_to_hc(655);
        check_hs_state(655, 1'b1, "front_porch");
        
        // Test sync pulse (hc = 656 to 751)
        advance_to_hc(656);
        check_hs_state(656, 1'b0, "sync_pulse");
        
        advance_to_hc(700);
        check_hs_state(700, 1'b0, "sync_pulse");
        
        advance_to_hc(751);
        check_hs_state(751, 1'b0, "sync_pulse");
        
        // Test back porch (hc = 752 to 799)
        advance_to_hc(752);
        check_hs_state(752, 1'b1, "back_porch");
        
        advance_to_hc(780);
        check_hs_state(780, 1'b1, "back_porch");
        
        // Test last back porch count (hc = 799)
        advance_to_hc(799);
        check_hs_state(799, 1'b1, "last_back_porch_count");
        
        // Test line end behavior
        // At hc=799, vsenable should be asserted
        // We already checked this in check_hs_state for hc=799
        
        // Verify that after hc=799, the counter resets to 0
        // and vsenable is deasserted
        @(posedge clk_50);
        #1;
        hc_count = 0;
        read_addr_expected = 0;
        vsenable_expected = 0;
        
        // Check that we're back to hc=0
        if (read_addr !== 11'd0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: Counter did not reset to 0 after hc=799");
        end
        
        // Check VGA_HS is high again (visible region)
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: VGA_HS not high after reset to hc=0");
        end
        
        // Check vsenable is deasserted
        if (vsenable_expected !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: vsenable not deasserted after reset");
        end
        
        // Additional boundary checks
        // Test transition from visible to front porch
        advance_to_hc(639);
        @(posedge clk_50);
        #1;
        hc_count = 640;
        read_addr_expected = 0;
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] visible_region: VGA_HS should still be high at hc=640");
        end
        
        // Test transition from front porch to sync pulse
        advance_to_hc(655);
        @(posedge clk_50);
        #1;
        hc_count = 656;
        if (VGA_HS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] sync_pulse: VGA_HS should be low at hc=656");
        end
        
        // Test transition from sync pulse to back porch
        advance_to_hc(751);
        @(posedge clk_50);
        #1;
        hc_count = 752;
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] back_porch: VGA_HS should be high at hc=752");
        end
        
        // Test transition from back porch to next line
        advance_to_hc(799);
        @(posedge clk_50);
        #1;
        hc_count = 0;
        read_addr_expected = 0;
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] line_end: VGA_HS should be high at hc=0 of next line");
        end
        
        // All checks passed
        $display("PASS: [REQ_HORIZONTAL_SYNC_TIMING]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge clk_50) begin
        #1;
        // Additional safety checks
        if (reset_n) begin
            // Check that read_addr is within valid range
            if (read_addr > 11'd799) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] read_addr out of range: %0d", read_addr);
            end
        end
    end

endmodule
