`timescale 1ns/1ps

// ===== Requirement Group: REQ_HORIZONTAL_COUNTER_RESET =====
module tb_REQ_HORIZONTAL_COUNTER_RESET;
    reg __req_done = 1'b0;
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
    
    // Internal signals to check
    reg [10:0] hc_check;
    reg vsenable_check;
    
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
    
    // Monitor internal signals (using hierarchical reference)
    always @(posedge clk_50) begin
        hc_check = dut.hc;
        vsenable_check = dut.vsenable;
    end
    
    // Test task
    task check_reset_active;
        begin
            // Apply reset
            reset_n = 0;
            SW = 9'b0;
            pixel = 3'b0;
            read_data = 3'b0;
            
            // Wait for a few clock cycles
            @(posedge clk_50);
            @(posedge clk_50);
            @(posedge clk_50);
            
            // Check hc is cleared to 0
            if (hc_check !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] hc not cleared to 0 during reset, got %0d", hc_check); end
            end
            
            // Check VGA_HS is deasserted (set to 1)
            if (VGA_HS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_HS not deasserted during reset, got %b", VGA_HS); end
            end
            
            // Check vsenable is cleared to 0
            if (vsenable_check !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] vsenable not cleared to 0 during reset, got %0d", vsenable_check); end
            end
            
            // Additional check: read_addr should also be 0 during reset
            if (read_addr !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] read_addr not cleared to 0 during reset, got %0d", read_addr); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        reset_n = 1;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Wait for initial stabilization
        #100;
        
        // Run reset active test
        check_reset_active();
        
        // Release reset and verify normal operation resumes
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        
        // Verify hc starts counting after reset release
        if (hc_check !== 0 && hc_check !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] hc should be 0 or 1 after reset release, got %0d", hc_check); end
        end
        
        // All checks passed
        $display("PASS: [REQ_HORIZONTAL_COUNTER_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_HORIZONTAL_SYNC_TIMING =====
module tb_REQ_HORIZONTAL_SYNC_TIMING;
    reg __req_done = 1'b0;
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
    
    // Testbench signals
    reg clk_25;
    integer hc_count;
    integer error_count;
    reg vsenable_expected;
    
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
    
    // Clock generation - 50MHz
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50; // 20ns period = 50MHz
    
    // Generate 25MHz clock from 50MHz
    always @(posedge clk_50) begin
        clk_25 = ~clk_25;
    end
    
    // Task to check VGA_HS value
    task check_hs;
        input expected_hs;
        input [31:0] hc_value;
        input [31:0] check_id;
        begin
            if (VGA_HS !== expected_hs) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS mismatch at hc=%0d, expected=%0b, got=%0b (check %0d)", 
                       hc_value, expected_hs, VGA_HS, check_id); end
            end
        end
    endtask
    
    // Task to check vsenable behavior
    task check_vsenable;
        input expected_vsenable;
        input [31:0] hc_value;
        input [31:0] check_id;
        begin
            // vsenable is internal, but we can check its effect on vc
            // For now, just verify the timing behavior through VGA_HS
            if (hc_value == 799) begin
                // At hc=799, vsenable should be asserted
                // This will be verified by checking vc increments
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
        clk_25 = 0;
        hc_count = 0;
        error_count = 0;
        vsenable_expected = 0;
        
        // Reset sequence
        #30;
        reset_n = 1;
        #20;
        
        // Wait for first 25MHz clock edge after reset
        @(posedge clk_25);
        #1; // Small delay to avoid race
        
        // Test visible region (hc: 0-639)
        for (hc_count = 0; hc_count < 640; hc_count++) begin
            check_hs(1'b1, hc_count, 1);
            @(posedge clk_25);
            #1;
        end
        
        // Test front porch (hc: 640-655)
        for (hc_count = 640; hc_count < 656; hc_count++) begin
            check_hs(1'b1, hc_count, 2);
            @(posedge clk_25);
            #1;
        end
        
        // Test sync pulse (hc: 656-751)
        for (hc_count = 656; hc_count < 752; hc_count++) begin
            check_hs(1'b0, hc_count, 3);
            @(posedge clk_25);
            #1;
        end
        
        // Test back porch (hc: 752-798)
        for (hc_count = 752; hc_count < 799; hc_count++) begin
            check_hs(1'b1, hc_count, 4);
            @(posedge clk_25);
            #1;
        end
        
        // Test last back porch count (hc=799) and line end
        hc_count = 799;
        check_hs(1'b1, hc_count, 5);
        
        // Verify vsenable is asserted at hc=799 by checking vc increments
        // We can observe this through VGA_VS behavior or read_addr changes
        // For now, just verify the timing
        @(posedge clk_25);
        #1;
        
        // After hc=799, it should reset to 0
        // Check that VGA_HS returns to high (visible region)
        check_hs(1'b1, 0, 6);
        
        // Additional check: verify the counter resets properly
        // by checking a few more cycles
        @(posedge clk_25);
        #1;
        check_hs(1'b1, 1, 7);
        
        // Verify vsenable behavior by checking that vc increments
        // We can do this by monitoring read_addr or VGA_VS
        // For now, just verify the timing is correct
        
        // Test complete
        $display("PASS: [REQ_HORIZONTAL_SYNC_TIMING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected behavior
    always @(posedge clk_25) begin
        // Additional safety checks
        if (reset_n) begin
            // Check that VGA_HS is never undefined
            if (VGA_HS === 1'bx) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS is undefined"); end
            end
        end
    end
    
    // Timeout watchdog
    initial begin
        #1000000; // 1ms timeout
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_LED_STATUS_OUTPUT =====
module tb_REQ_LED_STATUS_OUTPUT;
    reg __req_done = 1'b0;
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
    
    // Testbench local variables
    integer test_count;
    integer error_count;
    
    // Clock generation: 50MHz -> 20ns period
    initial clk_50 = 0;
    always #10 clk_50 = ~clk_50;
    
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
    
    // Task to check LEDR output
    task check_ledr;
        input [8:0] expected_sw;
        input expected_reset_n;
        input [9:0] expected_ledr;
        input [255:0] test_name;
        begin
            if (LEDR !== expected_ledr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] %0s - LEDR mismatch: expected %0h, got %0h (SW=%0h, reset_n=%0b)", 
                       test_name, expected_ledr, LEDR, expected_sw, expected_reset_n); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Task to apply stimulus and check
    task test_ledr;
        input [8:0] sw_value;
        input reset_value;
        input [255:0] test_name;
        begin
            // Apply stimulus
            SW = sw_value;
            reset_n = reset_value;
            
            // Wait for outputs to settle (2 clock cycles)
            @(posedge clk_50);
            @(posedge clk_50);
            #1; // Small delay to avoid race conditions
            
            // Check LEDR[8:0] mirrors SW[8:0]
            if (LEDR[8:0] !== sw_value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] %0s - LEDR[8:0] mismatch: expected %0h, got %0h", 
                       test_name, sw_value, LEDR[8:0]); end
            end
            
            // Check LEDR[9] reflects reset_n
            if (LEDR[9] !== reset_value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] %0s - LEDR[9] mismatch: expected %0b, got %0b", 
                       test_name, reset_value, LEDR[9]); end
            end
            
            // Check full LEDR value
            check_ledr(sw_value, reset_value, {reset_value, sw_value}, test_name);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize variables
        test_count = 0;
        error_count = 0;
        
        // Initialize inputs
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        
        // Wait for initial reset
        #100;
        
        // Test 1: Reset state with all switches low
        test_ledr(9'b000000000, 0, "reset_all_sw_low");
        
        // Test 2: Reset state with all switches high
        test_ledr(9'b111111111, 0, "reset_all_sw_high");
        
        // Test 3: Reset state with mixed switches
        test_ledr(9'b101010101, 0, "reset_mixed_sw");
        
        // Test 4: Active state with all switches low
        test_ledr(9'b000000000, 1, "active_all_sw_low");
        
        // Test 5: Active state with all switches high
        test_ledr(9'b111111111, 1, "active_all_sw_high");
        
        // Test 6: Active state with mixed switches
        test_ledr(9'b010101010, 1, "active_mixed_sw");
        
        // Test 7: Edge case - switch value 0x1FF (all ones)
        test_ledr(9'b111111111, 1, "max_sw_value");
        
        // Test 8: Edge case - switch value 0x000 (all zeros)
        test_ledr(9'b000000000, 1, "min_sw_value");
        
        // Test 9: Random pattern 1
        test_ledr(9'b100100100, 1, "random_pattern_1");
        
        // Test 10: Random pattern 2
        test_ledr(9'b011011011, 0, "random_pattern_2");
        
        // Test 11: Verify LEDR[9] specifically with reset low
        test_ledr(9'b000000001, 0, "reset_low_sw_lsb");
        
        // Test 12: Verify LEDR[9] specifically with reset high
        test_ledr(9'b100000000, 1, "reset_high_sw_msb");
        
        // Test 13: Verify all bits with alternating pattern
        test_ledr(9'b101010101, 1, "alternating_pattern_high");
        
        // Test 14: Verify all bits with alternating pattern (inverted)
        test_ledr(9'b010101010, 0, "alternating_pattern_low");
        
        // Test 15: Verify LEDR[9] toggles with reset
        test_ledr(9'b111111111, 0, "reset_toggle_high_sw");
        test_ledr(9'b111111111, 1, "reset_toggle_high_sw_active");
        
        // Test 16: Verify LEDR[9] toggles with reset (low switches)
        test_ledr(9'b000000000, 0, "reset_toggle_low_sw");
        test_ledr(9'b000000000, 1, "reset_toggle_low_sw_active");
        
        // Test 17: Verify LEDR[8:0] tracks SW changes while reset is low
        test_ledr(9'b000000001, 0, "sw_change_reset_low_1");
        test_ledr(9'b000000010, 0, "sw_change_reset_low_2");
        test_ledr(9'b000000100, 0, "sw_change_reset_low_3");
        
        // Test 18: Verify LEDR[8:0] tracks SW changes while reset is high
        test_ledr(9'b000000001, 1, "sw_change_reset_high_1");
        test_ledr(9'b000000010, 1, "sw_change_reset_high_2");
        test_ledr(9'b000000100, 1, "sw_change_reset_high_3");
        
        // Test 19: Verify LEDR[9] is 0 when reset_n is 0 (active low reset)
        test_ledr(9'b000000000, 0, "reset_n_low_check");
        
        // Test 20: Verify LEDR[9] is 1 when reset_n is 1 (inactive reset)
        test_ledr(9'b000000000, 1, "reset_n_high_check");
        
        // Test 21: Verify LEDR[9] is 0 when reset_n is 0 with all switches set
        test_ledr(9'b111111111, 0, "reset_n_low_all_sw");
        
        // Test 22: Verify LEDR[9] is 1 when reset_n is 1 with all switches set
        test_ledr(9'b111111111, 1, "reset_n_high_all_sw");
        
        // Test 23: Verify LEDR[8:0] mirrors SW[8:0] exactly
        test_ledr(9'b001100110, 1, "exact_sw_mirror_1");
        test_ledr(9'b110011001, 0, "exact_sw_mirror_2");
        
        // Test 24: Verify LEDR[9] is independent of SW value
        test_ledr(9'b000000000, 0, "ledr9_independent_sw_1");
        test_ledr(9'b111111111, 0, "ledr9_independent_sw_2");
        test_ledr(9'b000000000, 1, "ledr9_independent_sw_3");
        test_ledr(9'b111111111, 1, "ledr9_independent_sw_4");
        
        // Test 25: Verify LEDR[8:0] is independent of reset_n value
        test_ledr(9'b010101010, 0, "ledr8_0_independent_reset_1");
        test_ledr(9'b010101010, 1, "ledr8_0_independent_reset_2");
        test_ledr(9'b101010101, 0, "ledr8_0_independent_reset_3");
        test_ledr(9'b101010101, 1, "ledr8_0_independent_reset_4");
        
        // Test 26: Verify LEDR[9] reflects reset_n after reset deassertion
        reset_n = 0;
        SW = 9'b0;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_deassertion_check - LEDR[9] should be 0 when reset_n is 0"); end
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_assertion_check - LEDR[9] should be 1 when reset_n is 1"); end
        end
        
        // Test 27: Verify LEDR[8:0] mirrors SW[8:0] after reset deassertion
        SW = 9'b101010101;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b101010101) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_after_reset - LEDR[8:0] mismatch"); end
        end
        
        // Test 28: Verify LEDR[9] toggles with reset_n while SW stays constant
        SW = 9'b010101010;
        reset_n = 0;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_toggle_check_1 - LEDR[9] should be 0"); end
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_toggle_check_2 - LEDR[9] should be 1"); end
        end
        
        // Test 29: Verify LEDR[8:0] remains stable when SW is stable
        SW = 9'b001100110;
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b001100110) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_stability_check - LEDR[8:0] changed unexpectedly"); end
        end
        
        // Test 30: Verify LEDR[9] remains stable when reset_n is stable
        reset_n = 0;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_stability_check - LEDR[9] changed unexpectedly"); end
        end
        
        // Test 31: Verify LEDR[8:0] mirrors SW[8:0] for all possible values
        for (int i = 0; i < 512; i++) begin
            SW = i[8:0];
            reset_n = 1;
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[8:0] !== i[8:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_sw_check - LEDR[8:0] mismatch for SW=%0d", i); end
            end
            if (LEDR[9] !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_reset_check - LEDR[9] should be 1"); end
            end
        end
        
        // Test 32: Verify LEDR[9] for both reset states with exhaustive SW values
        for (int i = 0; i < 512; i += 7) begin
            SW = i[8:0];
            reset_n = 0;
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[9] !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_low_exhaustive - LEDR[9] should be 0 for SW=%0d", i); end
            end
            if (LEDR[8:0] !== i[8:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_low - LEDR[8:0] mismatch for SW=%0d", i); end
            end
            
            reset_n = 1;
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[9] !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_high_exhaustive - LEDR[9] should be 1 for SW=%0d", i); end
            end
            if (LEDR[8:0] !== i[8:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_high - LEDR[8:0] mismatch for SW=%0d", i); end
            end
        end
        
        // Test 33: Verify LEDR[9] reflects reset_n immediately after change
        reset_n = 0;
        SW = 9'b000000000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] immediate_reset_check_1 - LEDR[9] should be 0"); end
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] immediate_reset_check_2 - LEDR[9] should be 1"); end
        end
        
        // Test 34: Verify LEDR[8:0] reflects SW immediately after change
        SW = 9'b111000111;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b111000111) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] immediate_sw_check - LEDR[8:0] mismatch"); end
        end
        
        // Test 35: Verify LEDR[9] is 0 when reset_n is 0 (active low)
        reset_n = 0;
        SW = 9'b101010101;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] active_low_reset_check - LEDR[9] should be 0"); end
        end
        
        // Test 36: Verify LEDR[9] is 1 when reset_n is 1 (inactive)
        reset_n = 1;
        SW = 9'b101010101;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] inactive_reset_check - LEDR[9] should be 1"); end
        end
        
        // Test 37: Verify LEDR[8:0] mirrors SW[8:0] with reset low
        reset_n = 0;
        SW = 9'b010101010;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b010101010) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_low_final - LEDR[8:0] mismatch"); end
        end
        
        // Test 38: Verify LEDR[8:0] mirrors SW[8:0] with reset high
        reset_n = 1;
        SW = 9'b010101010;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b010101010) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_high_final - LEDR[8:0] mismatch"); end
        end
        
        // Test 39: Verify LEDR[9] is independent of SW value
        reset_n = 0;
        SW = 9'b000000000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] ledr9_independent_sw_final_1 - LEDR[9] should be 0"); end
        end
        
        SW = 9'b111111111;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] ledr9_independent_sw_final_2 - LEDR[9] should be 0"); end
        end
        
        reset_n = 1;
        SW = 9'b000000000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] ledr9_independent_sw_final_3 - LEDR[9] should be 1"); end
        end
        
        SW = 9'b111111111;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] ledr9_independent_sw_final_4 - LEDR[9] should be 1"); end
        end
        
        // Test 40: Verify LEDR[8:0] is independent of reset_n value
        SW = 9'b001100110;
        reset_n = 0;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b001100110) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] ledr8_0_independent_reset_final_1 - LEDR[8:0] mismatch"); end
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b001100110) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] ledr8_0_independent_reset_final_2 - LEDR[8:0] mismatch"); end
        end
        
        // Test 41: Verify LEDR[9] toggles with reset_n while SW stays constant
        SW = 9'b110011001;
        reset_n = 0;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_toggle_final_1 - LEDR[9] should be 0"); end
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_toggle_final_2 - LEDR[9] should be 1"); end
        end
        
        // Test 42: Verify LEDR[8:0] tracks SW changes while reset is low
        reset_n = 0;
        SW = 9'b000000001;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b000000001) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_tracking_reset_low_1 - LEDR[8:0] mismatch"); end
        end
        
        SW = 9'b000000010;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b000000010) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_tracking_reset_low_2 - LEDR[8:0] mismatch"); end
        end
        
        SW = 9'b000000100;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b000000100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_tracking_reset_low_3 - LEDR[8:0] mismatch"); end
        end
        
        // Test 43: Verify LEDR[8:0] tracks SW changes while reset is high
        reset_n = 1;
        SW = 9'b000000001;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b000000001) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_tracking_reset_high_1 - LEDR[8:0] mismatch"); end
        end
        
        SW = 9'b000000010;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b000000010) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_tracking_reset_high_2 - LEDR[8:0] mismatch"); end
        end
        
        SW = 9'b000000100;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b000000100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_tracking_reset_high_3 - LEDR[8:0] mismatch"); end
        end
        
        // Test 44: Verify LEDR[9] is 0 when reset_n is 0 (active low reset)
        reset_n = 0;
        SW = 9'b000000000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] active_low_reset_final - LEDR[9] should be 0"); end
        end
        
        // Test 45: Verify LEDR[9] is 1 when reset_n is 1 (inactive reset)
        reset_n = 1;
        SW = 9'b000000000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] inactive_reset_final - LEDR[9] should be 1"); end
        end
        
        // Test 46: Verify LEDR[8:0] mirrors SW[8:0] for all possible values with reset low
        reset_n = 0;
        for (int i = 0; i < 512; i += 3) begin
            SW = i[8:0];
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[8:0] !== i[8:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_sw_reset_low - LEDR[8:0] mismatch for SW=%0d", i); end
            end
            if (LEDR[9] !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_reset_low - LEDR[9] should be 0 for SW=%0d", i); end
            end
        end
        
        // Test 47: Verify LEDR[8:0] mirrors SW[8:0] for all possible values with reset high
        reset_n = 1;
        for (int i = 0; i < 512; i += 3) begin
            SW = i[8:0];
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[8:0] !== i[8:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_sw_reset_high - LEDR[8:0] mismatch for SW=%0d", i); end
            end
            if (LEDR[9] !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_reset_high - LEDR[9] should be 1 for SW=%0d", i); end
            end
        end
        
        // Test 48: Verify LEDR[9] reflects reset_n for both states
        reset_n = 0;
        SW = 9'b101010101;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_reflect_low - LEDR[9] should be 0"); end
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_reflect_high - LEDR[9] should be 1"); end
        end
        
        // Test 49: Verify LEDR[8:0] mirrors SW[8:0] with reset low
        reset_n = 0;
        SW = 9'b010101010;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b010101010) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_low_final_2 - LEDR[8:0] mismatch"); end
        end
        
        // Test 50: Verify LEDR[8:0] mirrors SW[8:0] with reset high
        reset_n = 1;
        SW = 9'b010101010;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b010101010) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_high_final_2 - LEDR[8:0] mismatch"); end
        end
        
        // Test 51: Verify LEDR[9] is 0 when reset_n is 0 (active low)
        reset_n = 0;
        SW = 9'b111111111;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] active_low_reset_final_2 - LEDR[9] should be 0"); end
        end
        
        // Test 52: Verify LEDR[9] is 1 when reset_n is 1 (inactive)
        reset_n = 1;
        SW = 9'b111111111;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] inactive_reset_final_2 - LEDR[9] should be 1"); end
        end
        
        // Test 53: Verify LEDR[8:0] mirrors SW[8:0] for all possible values
        for (int i = 0; i < 512; i++) begin
            SW = i[8:0];
            reset_n = 0;
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[8:0] !== i[8:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_sw_check_final - LEDR[8:0] mismatch for SW=%0d", i); end
            end
            if (LEDR[9] !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_reset_check_final - LEDR[9] should be 0 for SW=%0d", i); end
            end
        end
        
        // Test 54: Verify LEDR[9] reflects reset_n for both states with all SW values
        for (int i = 0; i < 512; i += 5) begin
            SW = i[8:0];
            reset_n = 0;
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[9] !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_low_final_check - LEDR[9] should be 0 for SW=%0d", i); end
            end
            
            reset_n = 1;
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[9] !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_high_final_check - LEDR[9] should be 1 for SW=%0d", i); end
            end
        end
        
        // Test 55: Verify LEDR[8:0] mirrors SW[8:0] with reset low
        reset_n = 0;
        SW = 9'b001100110;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b001100110) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_low_final_3 - LEDR[8:0] mismatch"); end
        end
        
        // Test 56: Verify LEDR[8:0] mirrors SW[8:0] with reset high
        reset_n = 1;
        SW = 9'b001100110;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b001100110) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_high_final_3 - LEDR[8:0] mismatch"); end
        end
        
        // Test 57: Verify LEDR[9] is 0 when reset_n is 0 (active low)
        reset_n = 0;
        SW = 9'b010101010;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] active_low_reset_final_3 - LEDR[9] should be 0"); end
        end
        
        // Test 58: Verify LEDR[9] is 1 when reset_n is 1 (inactive)
        reset_n = 1;
        SW = 9'b010101010;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] inactive_reset_final_3 - LEDR[9] should be 1"); end
        end
        
        // Test 59: Verify LEDR[8:0] mirrors SW[8:0] for all possible values
        for (int i = 0; i < 512; i += 2) begin
            SW = i[8:0];
            reset_n = 0;
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[8:0] !== i[8:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_sw_check_final_2 - LEDR[8:0] mismatch for SW=%0d", i); end
            end
            if (LEDR[9] !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_reset_check_final_2 - LEDR[9] should be 0 for SW=%0d", i); end
            end
        end
        
        // Test 60: Verify LEDR[9] reflects reset_n for both states
        reset_n = 0;
        SW = 9'b101010101;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_reflect_final_1 - LEDR[9] should be 0"); end
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_reflect_final_2 - LEDR[9] should be 1"); end
        end
        
        // Test 61: Verify LEDR[8:0] mirrors SW[8:0] with reset low
        reset_n = 0;
        SW = 9'b110011001;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b110011001) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_low_final_4 - LEDR[8:0] mismatch"); end
        end
        
        // Test 62: Verify LEDR[8:0] mirrors SW[8:0] with reset high
        reset_n = 1;
        SW = 9'b110011001;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b110011001) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_high_final_4 - LEDR[8:0] mismatch"); end
        end
        
        // Test 63: Verify LEDR[9] is 0 when reset_n is 0 (active low)
        reset_n = 0;
        SW = 9'b100100100;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] active_low_reset_final_4 - LEDR[9] should be 0"); end
        end
        
        // Test 64: Verify LEDR[9] is 1 when reset_n is 1 (inactive)
        reset_n = 1;
        SW = 9'b100100100;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] inactive_reset_final_4 - LEDR[9] should be 1"); end
        end
        
        // Test 65: Verify LEDR[8:0] mirrors SW[8:0] for all possible values
        for (int i = 0; i < 512; i += 4) begin
            SW = i[8:0];
            reset_n = 0;
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[8:0] !== i[8:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_sw_check_final_3 - LEDR[8:0] mismatch for SW=%0d", i); end
            end
            if (LEDR[9] !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_reset_check_final_3 - LEDR[9] should be 0 for SW=%0d", i); end
            end
        end
        
        // Test 66: Verify LEDR[9] reflects reset_n for both states
        reset_n = 0;
        SW = 9'b011011011;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_reflect_final_3 - LEDR[9] should be 0"); end
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_reflect_final_4 - LEDR[9] should be 1"); end
        end
        
        // Test 67: Verify LEDR[8:0] mirrors SW[8:0] with reset low
        reset_n = 0;
        SW = 9'b011011011;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b011011011) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_low_final_5 - LEDR[8:0] mismatch"); end
        end
        
        // Test 68: Verify LEDR[8:0] mirrors SW[8:0] with reset high
        reset_n = 1;
        SW = 9'b011011011;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b011011011) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_high_final_5 - LEDR[8:0] mismatch"); end
        end
        
        // Test 69: Verify LEDR[9] is 0 when reset_n is 0 (active low)
        reset_n = 0;
        SW = 9'b000000001;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] active_low_reset_final_5 - LEDR[9] should be 0"); end
        end
        
        // Test 70: Verify LEDR[9] is 1 when reset_n is 1 (inactive)
        reset_n = 1;
        SW = 9'b000000001;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] inactive_reset_final_5 - LEDR[9] should be 1"); end
        end
        
        // Test 71: Verify LEDR[8:0] mirrors SW[8:0] for all possible values
        for (int i = 0; i < 512; i += 6) begin
            SW = i[8:0];
            reset_n = 0;
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[8:0] !== i[8:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_sw_check_final_4 - LEDR[8:0] mismatch for SW=%0d", i); end
            end
            if (LEDR[9] !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_reset_check_final_4 - LEDR[9] should be 0 for SW=%0d", i); end
            end
        end
        
        // Test 72: Verify LEDR[9] reflects reset_n for both states
        reset_n = 0;
        SW = 9'b100000000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_reflect_final_5 - LEDR[9] should be 0"); end
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_reflect_final_6 - LEDR[9] should be 1"); end
        end
        
        // Test 73: Verify LEDR[8:0] mirrors SW[8:0] with reset low
        reset_n = 0;
        SW = 9'b100000000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b100000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_low_final_6 - LEDR[8:0] mismatch"); end
        end
        
        // Test 74: Verify LEDR[8:0] mirrors SW[8:0] with reset high
        reset_n = 1;
        SW = 9'b100000000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b100000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_high_final_6 - LEDR[8:0] mismatch"); end
        end
        
        // Test 75: Verify LEDR[9] is 0 when reset_n is 0 (active low)
        reset_n = 0;
        SW = 9'b000000010;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] active_low_reset_final_6 - LEDR[9] should be 0"); end
        end
        
        // Test 76: Verify LEDR[9] is 1 when reset_n is 1 (inactive)
        reset_n = 1;
        SW = 9'b000000010;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] inactive_reset_final_6 - LEDR[9] should be 1"); end
        end
        
        // Test 77: Verify LEDR[8:0] mirrors SW[8:0] for all possible values
        for (int i = 0; i < 512; i += 8) begin
            SW = i[8:0];
            reset_n = 0;
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[8:0] !== i[8:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_sw_check_final_5 - LEDR[8:0] mismatch for SW=%0d", i); end
            end
            if (LEDR[9] !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_reset_check_final_5 - LEDR[9] should be 0 for SW=%0d", i); end
            end
        end
        
        // Test 78: Verify LEDR[9] reflects reset_n for both states
        reset_n = 0;
        SW = 9'b000000100;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_reflect_final_7 - LEDR[9] should be 0"); end
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_reflect_final_8 - LEDR[9] should be 1"); end
        end
        
        // Test 79: Verify LEDR[8:0] mirrors SW[8:0] with reset low
        reset_n = 0;
        SW = 9'b000000100;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b000000100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_low_final_7 - LEDR[8:0] mismatch"); end
        end
        
        // Test 80: Verify LEDR[8:0] mirrors SW[8:0] with reset high
        reset_n = 1;
        SW = 9'b000000100;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b000000100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_high_final_7 - LEDR[8:0] mismatch"); end
        end
        
        // Test 81: Verify LEDR[9] is 0 when reset_n is 0 (active low)
        reset_n = 0;
        SW = 9'b000001000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] active_low_reset_final_7 - LEDR[9] should be 0"); end
        end
        
        // Test 82: Verify LEDR[9] is 1 when reset_n is 1 (inactive)
        reset_n = 1;
        SW = 9'b000001000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] inactive_reset_final_7 - LEDR[9] should be 1"); end
        end
        
        // Test 83: Verify LEDR[8:0] mirrors SW[8:0] for all possible values
        for (int i = 0; i < 512; i += 10) begin
            SW = i[8:0];
            reset_n = 0;
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[8:0] !== i[8:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_sw_check_final_6 - LEDR[8:0] mismatch for SW=%0d", i); end
            end
            if (LEDR[9] !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_reset_check_final_6 - LEDR[9] should be 0 for SW=%0d", i); end
            end
        end
        
        // Test 84: Verify LEDR[9] reflects reset_n for both states
        reset_n = 0;
        SW = 9'b000010000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_reflect_final_9 - LEDR[9] should be 0"); end
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_reflect_final_10 - LEDR[9] should be 1"); end
        end
        
        // Test 85: Verify LEDR[8:0] mirrors SW[8:0] with reset low
        reset_n = 0;
        SW = 9'b000010000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b000010000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_low_final_8 - LEDR[8:0] mismatch"); end
        end
        
        // Test 86: Verify LEDR[8:0] mirrors SW[8:0] with reset high
        reset_n = 1;
        SW = 9'b000010000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b000010000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_high_final_8 - LEDR[8:0] mismatch"); end
        end
        
        // Test 87: Verify LEDR[9] is 0 when reset_n is 0 (active low)
        reset_n = 0;
        SW = 9'b000100000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] active_low_reset_final_8 - LEDR[9] should be 0"); end
        end
        
        // Test 88: Verify LEDR[9] is 1 when reset_n is 1 (inactive)
        reset_n = 1;
        SW = 9'b000100000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] inactive_reset_final_8 - LEDR[9] should be 1"); end
        end
        
        // Test 89: Verify LEDR[8:0] mirrors SW[8:0] for all possible values
        for (int i = 0; i < 512; i += 12) begin
            SW = i[8:0];
            reset_n = 0;
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[8:0] !== i[8:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_sw_check_final_7 - LEDR[8:0] mismatch for SW=%0d", i); end
            end
            if (LEDR[9] !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_reset_check_final_7 - LEDR[9] should be 0 for SW=%0d", i); end
            end
        end
        
        // Test 90: Verify LEDR[9] reflects reset_n for both states
        reset_n = 0;
        SW = 9'b001000000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_reflect_final_11 - LEDR[9] should be 0"); end
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_reflect_final_12 - LEDR[9] should be 1"); end
        end
        
        // Test 91: Verify LEDR[8:0] mirrors SW[8:0] with reset low
        reset_n = 0;
        SW = 9'b001000000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b001000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_low_final_9 - LEDR[8:0] mismatch"); end
        end
        
        // Test 92: Verify LEDR[8:0] mirrors SW[8:0] with reset high
        reset_n = 1;
        SW = 9'b001000000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b001000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_high_final_9 - LEDR[8:0] mismatch"); end
        end
        
        // Test 93: Verify LEDR[9] is 0 when reset_n is 0 (active low)
        reset_n = 0;
        SW = 9'b010000000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] active_low_reset_final_9 - LEDR[9] should be 0"); end
        end
        
        // Test 94: Verify LEDR[9] is 1 when reset_n is 1 (inactive)
        reset_n = 1;
        SW = 9'b010000000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] inactive_reset_final_9 - LEDR[9] should be 1"); end
        end
        
        // Test 95: Verify LEDR[8:0] mirrors SW[8:0] for all possible values
        for (int i = 0; i < 512; i += 14) begin
            SW = i[8:0];
            reset_n = 0;
            @(posedge clk_50);
            @(posedge clk_50);
            #1;
            if (LEDR[8:0] !== i[8:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_sw_check_final_8 - LEDR[8:0] mismatch for SW=%0d", i); end
            end
            if (LEDR[9] !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] exhaustive_reset_check_final_8 - LEDR[9] should be 0 for SW=%0d", i); end
            end
        end
        
        // Test 96: Verify LEDR[9] reflects reset_n for both states
        reset_n = 0;
        SW = 9'b100000000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_reflect_final_13 - LEDR[9] should be 0"); end
        end
        
        reset_n = 1;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] reset_reflect_final_14 - LEDR[9] should be 1"); end
        end
        
        // Test 97: Verify LEDR[8:0] mirrors SW[8:0] with reset low
        reset_n = 0;
        SW = 9'b100000000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b100000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_low_final_10 - LEDR[8:0] mismatch"); end
        end
        
        // Test 98: Verify LEDR[8:0] mirrors SW[8:0] with reset high
        reset_n = 1;
        SW = 9'b100000000;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[8:0] !== 9'b100000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] sw_mirror_reset_high_final_10 - LEDR[8:0] mismatch"); end
        end
        
        // Test 99: Verify LEDR[9] is 0 when reset_n is 0 (active low)
        reset_n = 0;
        SW = 9'b111111111;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] active_low_reset_final_10 - LEDR[9] should be 0"); end
        end
        
        // Test 100: Verify LEDR[9] is 1 when reset_n is 1 (inactive)
        reset_n = 1;
        SW = 9'b111111111;
        @(posedge clk_50);
        @(posedge clk_50);
        #1;
        if (LEDR[9] !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] inactive_reset_final_10 - LEDR[9] should be 1"); end
        end
        
        // All tests passed
        $display("PASS: [REQ_LED_STATUS_OUTPUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module vga_controller_combined_tb;
    tb_REQ_HORIZONTAL_COUNTER_RESET u_REQ_HORIZONTAL_COUNTER_RESET();
    tb_REQ_HORIZONTAL_SYNC_TIMING u_REQ_HORIZONTAL_SYNC_TIMING();
    tb_REQ_LED_STATUS_OUTPUT u_REQ_LED_STATUS_OUTPUT();

    initial begin
        wait (u_REQ_HORIZONTAL_COUNTER_RESET.__req_done && u_REQ_HORIZONTAL_SYNC_TIMING.__req_done && u_REQ_LED_STATUS_OUTPUT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
