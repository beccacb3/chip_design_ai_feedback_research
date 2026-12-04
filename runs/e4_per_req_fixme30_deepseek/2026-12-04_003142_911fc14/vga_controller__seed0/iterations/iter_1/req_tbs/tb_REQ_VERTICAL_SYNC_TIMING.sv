`timescale 1ns/1ps

module tb_REQ_VERTICAL_SYNC_TIMING;
    // DUT signals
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
    integer vc_count = 0;
    integer hc_count = 0;
    integer frame_count = 0;
    reg vsenable_expected = 1;
    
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
    
    // Clock generation - 50MHz
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50; // 20ns period = 50MHz
    
    // Task to check VGA_VS value
    task check_vga_vs;
        input expected_vs;
        input [127:0] scenario_name;
        begin
            if (VGA_VS !== expected_vs) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS mismatch in %0s: expected %0b, got %0b (vc=%0d)", 
                       scenario_name, expected_vs, VGA_VS, vc_count);
            end
        end
    endtask
    
    // Task to check vc counter behavior
    task check_vc_value;
        input [10:0] expected_vc;
        input [127:0] scenario_name;
        begin
            if (vc_count !== expected_vc) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] vc mismatch in %0s: expected %0d, got %0d", 
                       scenario_name, expected_vc, vc_count);
            end
        end
    endtask
    
    // Task to wait for one 25MHz clock cycle (2 clk_50 cycles)
    task wait_clk_25;
        begin
            @(posedge clk_50);
            #1;
            @(posedge clk_50);
            #1;
        end
    endtask
    
    // Task to advance one horizontal line by monitoring VGA_HS
    task advance_horizontal_line;
        reg prev_hs;
        begin
            prev_hs = VGA_HS;
            // Wait for VGA_HS to go low (start of sync pulse)
            while (VGA_HS === prev_hs) begin
                @(posedge clk_50);
                #1;
            end
            // Wait for VGA_HS to go high (end of sync pulse)
            while (VGA_HS !== 1'b1) begin
                @(posedge clk_50);
                #1;
            end
            // Wait for next line to start (VGA_HS goes low again)
            while (VGA_HS !== 1'b0) begin
                @(posedge clk_50);
                #1;
            end
            // Now we're at the start of a new line
            hc_count = 0;
        end
    endtask
    
    // Task to reset DUT
    task reset_dut;
        begin
            reset_n = 0;
            SW = 9'b0;
            pixel = 3'b0;
            read_data = 3'b0;
            repeat(4) @(posedge clk_50);
            #1;
            reset_n = 1;
            repeat(2) @(posedge clk_50);
            #1;
        end
    endtask
    
    // Task to initialize counters
    task init_counters;
        begin
            hc_count = 0;
            vc_count = 0;
            frame_count = 0;
            vsenable_expected = 1;
        end
    endtask
    
    // Task to track vc counter based on VGA_HS transitions
    task track_vc;
        begin
            // After each horizontal line, vc should increment
            if (vc_count < 523) begin
                vc_count = vc_count + 1;
            end else begin
                vc_count = 0;
                frame_count = frame_count + 1;
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        init_counters();
        reset_dut();
        
        // Wait for reset to complete and DUT to start
        repeat(10) @(posedge clk_50);
        #1;
        
        // Test visible region (vc: 0-479)
        $display("Testing visible region...");
        for (int i = 0; i < 480; i++) begin
            // Check VGA_VS should be high in visible region
            check_vga_vs(1'b1, "visible_region");
            check_vc_value(i, "visible_region");
            
            // Advance one horizontal line
            advance_horizontal_line();
            track_vc();
        end
        
        // Test front porch (vc: 480-490)
        $display("Testing front porch...");
        for (int i = 480; i < 491; i++) begin
            check_vga_vs(1'b1, "front_porch");
            check_vc_value(i, "front_porch");
            
            advance_horizontal_line();
            track_vc();
        end
        
        // Test sync pulse (vc: 491-492)
        $display("Testing sync pulse...");
        for (int i = 491; i < 493; i++) begin
            check_vga_vs(1'b0, "sync_pulse");
            check_vc_value(i, "sync_pulse");
            
            advance_horizontal_line();
            track_vc();
        end
        
        // Test back porch (vc: 493-522)
        $display("Testing back porch...");
        for (int i = 493; i < 523; i++) begin
            check_vga_vs(1'b1, "back_porch");
            check_vc_value(i, "back_porch");
            
            advance_horizontal_line();
            track_vc();
        end
        
        // Test last back porch count (vc = 523, should reset to 0)
        $display("Testing last back porch count...");
        check_vc_value(523, "last_back_porch_count");
        check_vga_vs(1'b1, "last_back_porch_count");
        
        advance_horizontal_line();
        track_vc();
        
        // Check that vc reset to 0
        check_vc_value(0, "frame_end");
        check_vga_vs(1'b1, "frame_end");
        
        // Verify frame counter incremented
        if (frame_count != 1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] Frame counter mismatch: expected 1, got %0d", frame_count);
        end
        
        // Test complete frame
        $display("Testing complete frame...");
        for (int i = 0; i < 524; i++) begin
            if (i < 480) begin
                check_vga_vs(1'b1, "visible_region");
            end else if (i < 491) begin
                check_vga_vs(1'b1, "front_porch");
            end else if (i < 493) begin
                check_vga_vs(1'b0, "sync_pulse");
            end else begin
                check_vga_vs(1'b1, "back_porch");
            end
            check_vc_value(i, "full_frame");
            
            advance_horizontal_line();
            track_vc();
        end
        
        // Check reset to 0
        check_vc_value(0, "frame_end");
        
        // All tests passed
        $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge clk_50) begin
        #1;
        // Additional safety checks
        if (reset_n && (vc_count > 523)) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] vc counter exceeded 523: %0d", vc_count);
        end
    end

endmodule
