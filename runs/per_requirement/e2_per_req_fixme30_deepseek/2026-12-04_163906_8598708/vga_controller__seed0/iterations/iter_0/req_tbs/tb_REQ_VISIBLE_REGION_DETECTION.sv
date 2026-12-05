module tb_REQ_VISIBLE_REGION_DETECTION;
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
    
    // Internal signals for monitoring
    logic clk_25;
    logic [10:0] hc;
    logic [10:0] vc;
    logic vidon;
    
    // Clock generation
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50; // 50MHz clock
    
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
    
    // Monitor internal signals (assuming they are accessible via hierarchical reference)
    // Note: This assumes the DUT has these internal signals accessible
    assign clk_25 = dut.clk_25;
    assign hc = dut.hc;
    assign vc = dut.vc;
    assign vidon = dut.vidon;
    
    // Testbench control
    initial begin
        // Initialize inputs
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Apply reset
        #30;
        reset_n = 1;
        #20;
        
        // Wait for first frame to start
        wait (hc == 0 && vc == 0);
        #10;
        
        // Test visible region (hc < 640 && vc < 480)
        test_visible_region();
        
        // Test non-visible region (hc >= 640 || vc >= 480)
        test_non_visible_region();
        
        // All tests passed
        $display("PASS: [REQ_VISIBLE_REGION_DETECTION]");
        $finish;
    end
    
    // Task to test visible region
    task test_visible_region();
        integer test_count;
        begin
            test_count = 0;
            // Test multiple points in visible region
            // Wait for visible region and check vidon
            for (int i = 0; i < 10; i++) begin
                // Wait for a position in visible region
                wait (hc < 640 && vc < 480);
                #5; // Sample after settling
                
                if (vidon !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon not asserted in visible region at hc=%0d, vc=%0d", hc, vc);
                end
                
                // Move to next position
                #20;
                test_count++;
            end
            
            // Also test specific boundary points
            // Test hc=639, vc=479 (last visible pixel)
            wait (hc == 639 && vc == 479);
            #5;
            if (vidon !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon not asserted at boundary hc=639, vc=479");
            end
            
            // Test hc=0, vc=0 (first visible pixel)
            wait (hc == 0 && vc == 0);
            #5;
            if (vidon !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon not asserted at boundary hc=0, vc=0");
            end
        end
    endtask
    
    // Task to test non-visible region
    task test_non_visible_region();
        begin
            // Test hc >= 640 (horizontal non-visible)
            // Wait for hc to reach 640
            wait (hc == 640 && vc < 480);
            #5;
            if (vidon !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon asserted in non-visible region at hc=640, vc=%0d", vc);
            end
            
            // Test vc >= 480 (vertical non-visible)
            // Wait for vc to reach 480
            wait (vc == 480);
            #5;
            if (vidon !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon asserted in non-visible region at hc=%0d, vc=480", hc);
            end
            
            // Test hc >= 640 and vc >= 480 (both non-visible)
            wait (hc >= 640 && vc >= 480);
            #5;
            if (vidon !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon asserted in non-visible region at hc=%0d, vc=%0d", hc, vc);
            end
            
            // Test maximum counter values
            wait (hc == 799 && vc == 524); // Assuming standard VGA timing
            #5;
            if (vidon !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon asserted at maximum counter values hc=799, vc=524");
            end
        end
    endtask
    
    // Monitor for unexpected vidon behavior
    always @(posedge clk_25) begin
        if (reset_n) begin
            // Check vidon consistency
            if (vidon !== (hc < 640 && vc < 480)) begin
                $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon mismatch at hc=%0d, vc=%0d, vidon=%0b", hc, vc, vidon);
            end
        end
    end
    
endmodule
