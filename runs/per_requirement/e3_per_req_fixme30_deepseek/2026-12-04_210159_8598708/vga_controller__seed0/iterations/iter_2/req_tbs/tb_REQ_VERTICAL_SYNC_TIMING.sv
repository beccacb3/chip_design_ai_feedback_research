module tb_REQ_VERTICAL_SYNC_TIMING;
    // DUT interface signals
    logic reset_n;
    logic clk_50;
    logic [8:0] SW;
    logic [2:0] pixel;
    logic [2:0] read_data;
    logic [3:0] VGA_R;
    logic [3:0] VGA_G;
    logic [3:0] VGA_B;
    logic [9:0] LEDR;
    logic VGA_VS;
    logic VGA_HS;
    logic [10:0] read_addr;
    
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
    
    // Clock generation
    initial begin
        clk_50 = 0;
        forever #10 clk_50 = ~clk_50; // 50MHz clock, 20ns period
    end
    
    // Task to wait for one full horizontal line completion
    // Waits until hc reaches 799 (end of line), then waits for vc to increment
    task wait_horizontal_line();
        begin
            // Wait for hc to reach 799 (end of horizontal line)
            @(posedge clk_50);
            while (dut.hc !== 799) begin
                @(posedge clk_50);
            end
            // Wait for the next clock edge where vc increments
            @(posedge clk_50);
            #1; // Allow combinational logic to settle
        end
    endtask
    
    // Task to check VGA_VS value
    task check_vga_vs(input int expected_vc_val, input logic expected_vs, input string scenario);
        begin
            if (VGA_VS !== expected_vs) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] %s: vc=%0d, expected VGA_VS=%b, got %b", 
                       scenario, expected_vc_val, expected_vs, VGA_VS);
            end
        end
    endtask
    
    // Task to check vc value
    task check_vc(input int expected_vc_val, input string scenario);
        begin
            if (dut.vc !== expected_vc_val) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] %s: expected vc=%0d, got %0d", 
                       scenario, expected_vc_val, dut.vc);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Reset the DUT
        @(posedge clk_50);
        #1;
        reset_n = 1;
        
        // Wait for reset to complete
        repeat (10) @(posedge clk_50);
        #1;
        
        // Test visible region (vc < 480)
        // Verify initial state (vc=0, visible region)
        check_vc(0, "visible_region");
        check_vga_vs(0, 1'b1, "visible_region");
        
        // Test visible region boundary (vc=1 through vc=479)
        for (int line = 1; line <= 479; line++) begin
            wait_horizontal_line();
            check_vc(line, "visible_region");
            check_vga_vs(line, 1'b1, "visible_region");
        end
        
        // Now at vc=479 (last visible line)
        check_vc(479, "visible_region");
        check_vga_vs(479, 1'b1, "visible_region");
        
        // Test front porch region (480 <= vc < 491)
        for (int vc = 480; vc < 491; vc++) begin
            wait_horizontal_line();
            check_vc(vc, "front_porch");
            check_vga_vs(vc, 1'b1, "front_porch");
        end
        
        // Test sync pulse region (491 <= vc < 493)
        for (int vc = 491; vc < 493; vc++) begin
            wait_horizontal_line();
            check_vc(vc, "sync_pulse");
            check_vga_vs(vc, 1'b0, "sync_pulse");
        end
        
        // Test back porch region (493 <= vc < 524)
        for (int vc = 493; vc < 524; vc++) begin
            wait_horizontal_line();
            check_vc(vc, "back_porch");
            check_vga_vs(vc, 1'b1, "back_porch");
        end
        
        // Now at vc=523, last back porch count
        check_vc(523, "last_back_porch_count");
        check_vga_vs(523, 1'b1, "last_back_porch_count");
        
        // Test frame end: vc should reset to 0 after 523
        wait_horizontal_line();
        check_vc(0, "frame_end");
        check_vga_vs(0, 1'b1, "frame_end");
        
        // Verify vsenable behavior by checking vc increments correctly
        // This is implicitly verified by all the vc checks above
        
        // Test complete frame cycle
        // Advance through one full frame and verify reset
        for (int line = 0; line < 524; line++) begin
            wait_horizontal_line();
        end
        
        // Should be back at vc=0
        check_vc(0, "frame_end");
        check_vga_vs(0, 1'b1, "frame_end");
        
        // All checks passed
        $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
        $finish;
    end
    
endmodule
