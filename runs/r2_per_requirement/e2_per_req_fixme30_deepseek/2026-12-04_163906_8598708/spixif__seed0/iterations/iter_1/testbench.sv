`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET_INIT =====
module tb_REQ_RESET_INIT;
    reg __req_done = 1'b0;
    // DUT signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE, SS, SCK, MOSI;
    logic [7:0] RD;
    
    // Clock generation
    logic clk_tb;
    initial begin
        clk_tb = 0;
        forever #5 clk_tb = ~clk_tb;
    end
    assign Clk = clk_tb;
    
    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );
    
    // Task to check reset state
    task check_reset_state;
        input string check_name;
        begin
            // Check all outputs are in reset state
            if (FRE !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not cleared after reset (got %0d)", FRE); end
            end
            if (FWE !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not cleared after reset (got %0d)", FWE); end
            end
            if (RD !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not cleared after reset (got %0h)", RD); end
            end
            if (SS !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SS not high after reset (got %0d)", SS); end
            end
            if (SCK !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not low after reset (got %0d)", SCK); end
            end
            if (MOSI !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not low after reset (got %0d)", MOSI); end
            end
            $display("PASS: %s", check_name);
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize inputs
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'h000;
        MISO = 0;
        
        // Wait for clock to start
        @(posedge Clk);
        @(negedge Clk);
        
        // Test 1: Assert reset and check all outputs immediately
        Rst = 1;
        #1; // Small delay for reset to propagate
        
        // Check reset state
        check_reset_state("reset_active");
        
        // Test 2: Keep reset asserted and change inputs
        // This verifies reset overrides any input changes
        LSB = 1;
        Mode = 2'b11;
        Rate = 3'b111;
        DAV = 1;
        TD = 9'h1FF;
        MISO = 1;
        #10;
        
        // Check outputs still in reset state
        check_reset_state("reset_active_with_stimulus");
        
        // Test 3: Release reset and verify outputs remain in reset state
        // until DAV triggers operation
        Rst = 0;
        #1;
        
        // After reset release, outputs should remain in reset state
        if (FRE !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not cleared after reset release (got %0d)", FRE); end
        end
        if (FWE !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not cleared after reset release (got %0d)", FWE); end
        end
        if (SS !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SS not high after reset release (got %0d)", SS); end
        end
        if (SCK !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not low after reset release (got %0d)", SCK); end
        end
        if (MOSI !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not low after reset release (got %0d)", MOSI); end
        end
        if (RD !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not cleared after reset release (got %0h)", RD); end
        end
        
        $display("PASS: [REQ_RESET_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_CONFIG_CAPTURE =====
module tb_REQ_CONFIG_CAPTURE;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, LSB, DAV, MISO;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Testbench control
    integer test_count = 0;
    reg [7:0] expected_rd;
    
    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to reset DUT
    task reset_dut;
        begin
            Rst = 1;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 0;
            TD = 9'b0;
            MISO = 0;
            @(posedge Clk);
            #1;
            Rst = 0;
            // Wait for DUT to settle after reset
            repeat (4) @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to configure and start transfer
    task start_transfer;
        input lsb_val;
        input [1:0] mode_val;
        input [2:0] rate_val;
        input [8:0] td_val;
        begin
            // Set configuration while SS is high (deasserted)
            LSB = lsb_val;
            Mode = mode_val;
            Rate = rate_val;
            TD = td_val;
            
            // Verify SS is high before asserting DAV
            @(posedge Clk);
            #1;
            if (SS !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS not high before transfer"); end
            end
            
            // Assert DAV to start transfer
            DAV = 1;
            @(posedge Clk);
            #1;
            DAV = 0;
        end
    endtask
    
    // Task to wait for transfer completion
    task wait_for_completion;
        begin
            // Wait for FWE to be asserted
            wait(FWE == 1);
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check configuration capture
    task check_config_capture;
        input [2:0] expected_rate;
        input [1:0] expected_mode;
        input expected_lsb;
        input string test_name;
        begin
            // Verify the transfer completed successfully
            if (FWE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - FWE not asserted after transfer", test_name); end
            end
            
            // Verify SS went low during transfer
            // (This is checked implicitly by the transfer completing)
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 1: config_capture_active
    task test_config_capture_active;
        begin
            reset_dut();
            start_transfer(0, 2'b00, 3'b000, 9'h0AA);
            wait_for_completion();
            check_config_capture(3'b000, 2'b00, 0, "config_capture_active");
        end
    endtask
    
    // Test 2: lsb_first_selected
    task test_lsb_first;
        begin
            reset_dut();
            start_transfer(1, 2'b00, 3'b001, 9'h0AA);
            wait_for_completion();
            check_config_capture(3'b001, 2'b00, 1, "lsb_first_selected");
        end
    endtask
    
    // Test 3: msb_first_selected
    task test_msb_first;
        begin
            reset_dut();
            start_transfer(0, 2'b00, 3'b010, 9'h0AA);
            wait_for_completion();
            check_config_capture(3'b010, 2'b00, 0, "msb_first_selected");
        end
    endtask
    
    // Test 4: mode_zero
    task test_mode_zero;
        begin
            reset_dut();
            start_transfer(0, 2'b00, 3'b011, 9'h0AA);
            wait_for_completion();
            check_config_capture(3'b011, 2'b00, 0, "mode_zero");
        end
    endtask
    
    // Test 5: mode_three
    task test_mode_three;
        begin
            reset_dut();
            start_transfer(0, 2'b11, 3'b100, 9'h0AA);
            wait_for_completion();
            check_config_capture(3'b100, 2'b11, 0, "mode_three");
        end
    endtask
    
    // Test 6: rate_max
    task test_rate_max;
        begin
            reset_dut();
            start_transfer(0, 2'b01, 3'b111, 9'h0AA);
            wait_for_completion();
            check_config_capture(3'b111, 2'b01, 0, "rate_max");
        end
    endtask
    
    // Test 7: mode_one
    task test_mode_one;
        begin
            reset_dut();
            start_transfer(0, 2'b01, 3'b101, 9'h0AA);
            wait_for_completion();
            check_config_capture(3'b101, 2'b01, 0, "mode_one");
        end
    endtask
    
    // Test 8: mode_two
    task test_mode_two;
        begin
            reset_dut();
            start_transfer(0, 2'b10, 3'b110, 9'h0AA);
            wait_for_completion();
            check_config_capture(3'b110, 2'b10, 0, "mode_two");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        
        // Run all tests
        test_config_capture_active();
        test_lsb_first();
        test_msb_first();
        test_mode_zero();
        test_mode_three();
        test_rate_max();
        test_mode_one();
        test_mode_two();
        
        // All tests passed
        $display("PASS: [REQ_CONFIG_CAPTURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_LOAD_AND_START =====
module tb_REQ_LOAD_AND_START;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, LSB, DAV, MISO;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Testbench control
    integer test_count = 0;
    
    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to apply reset with proper settling time
    task apply_reset();
        begin
            Rst = 1;
            DAV = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            TD = 9'b0;
            MISO = 0;
            @(posedge Clk);
            #1;
            Rst = 0;
            // Wait for DUT to fully initialize after reset deassertion
            repeat (3) @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check idle state (SS high, no transfer)
    task check_idle(input string scenario);
        begin
            if (SS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: SS should be high when idle, got %b", scenario, SS); end
            end
            if (FRE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FRE should be low when idle, got %b", scenario, FRE); end
            end
            if (FWE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FWE should be low when idle, got %b", scenario, FWE); end
            end
        end
    endtask
    
    // Task to check load behavior
    task check_load(input [8:0] td_value, input string scenario);
        begin
            // Apply DAV
            DAV = 1;
            TD = td_value;
            @(posedge Clk);
            #1;
            
            // Check SS asserted (low)
            if (SS !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: SS should be low after load, got %b", scenario, SS); end
            end
            
            // Check that transfer started (FRE should be low)
            if (FRE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: FRE should be low during transfer, got %b", scenario, FRE); end
            end
            
            // Check MOSI matches first bit of TD based on LSB setting
            if (LSB == 1'b0) begin
                // MSB first
                if (MOSI !== td_value[8]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: MOSI should be TD[8]=%b (MSB first), got %b", scenario, td_value[8], MOSI); end
                end
            end else begin
                // LSB first
                if (MOSI !== td_value[0]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] %s: MOSI should be TD[0]=%b (LSB first), got %b", scenario, td_value[0], MOSI); end
                end
            end
            
            // Deassert DAV
            DAV = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to complete a transfer (wait for SS to go high)
    task complete_transfer();
        begin
            integer wait_count;
            wait_count = 0;
            // Wait for SS to go high (transfer complete)
            while (SS !== 1'b1 && wait_count < 200) begin
                @(posedge Clk);
                #1;
                wait_count = wait_count + 1;
            end
            if (wait_count >= 200) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Transfer did not complete within expected time"); end
            end
        end
    endtask
    
    // Test 1: new_data_available - basic load with MSB first
    task test_new_data_available();
        begin
            apply_reset();
            check_idle("new_data_available");
            
            // Configure for MSB first, mode 0
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load data with read bit (TD[8]=1)
            check_load(9'b1_1010_1010, "new_data_available");
            
            // Complete the transfer
            complete_transfer();
            check_idle("new_data_available_after");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: load_with_read_bit - verify direction bit handling
    task test_load_with_read_bit();
        begin
            apply_reset();
            check_idle("load_with_read_bit");
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load with read bit set (TD[8]=1)
            check_load(9'b1_0101_0101, "load_with_read_bit");
            
            // Verify MOSI first bit is 1 (read bit)
            if (MOSI !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] load_with_read_bit: MOSI should be 1 (read bit), got %b", MOSI); end
            end
            
            complete_transfer();
            check_idle("load_with_read_bit_after");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: load_with_write_bit - verify direction bit handling
    task test_load_with_write_bit();
        begin
            apply_reset();
            check_idle("load_with_write_bit");
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load with write bit clear (TD[8]=0)
            check_load(9'b0_1010_1010, "load_with_write_bit");
            
            // Verify MOSI first bit is 0 (write bit)
            if (MOSI !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] load_with_write_bit: MOSI should be 0 (write bit), got %b", MOSI); end
            end
            
            complete_transfer();
            check_idle("load_with_write_bit_after");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: idle_without_data - verify no transfer when DAV low
    task test_idle_without_data();
        begin
            apply_reset();
            check_idle("idle_without_data");
            
            // Keep DAV low, verify no transfer starts
            DAV = 0;
            TD = 9'b0;
            
            // Wait several clock cycles
            repeat (5) @(posedge Clk);
            #1;
            
            // Verify still idle
            check_idle("idle_without_data_after_wait");
            
            // Verify SS remains high
            if (SS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] idle_without_data: SS should remain high without DAV, got %b", SS); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: LSB first mode load
    task test_lsb_first_load();
        begin
            apply_reset();
            check_idle("lsb_first_load");
            
            LSB = 1;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Load data with LSB first
            check_load(9'b1_1010_1010, "lsb_first_load");
            
            // Verify MOSI first bit is TD[0] (LSB)
            if (MOSI !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] lsb_first_load: MOSI should be TD[0]=0 (LSB first), got %b", MOSI); end
            end
            
            complete_transfer();
            check_idle("lsb_first_load_after");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 6: Different SPI modes
    task test_different_modes();
        begin
            integer mode;
            for (mode = 0; mode < 4; mode = mode + 1) begin
                apply_reset();
                check_idle("different_modes");
                
                LSB = 0;
                Mode = mode[1:0];
                Rate = 3'b001;
                
                // Load data
                check_load(9'b1_1100_0011, "different_modes");
                
                complete_transfer();
                check_idle("different_modes_after");
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 7: Different rates
    task test_different_rates();
        begin
            integer rate;
            for (rate = 0; rate < 8; rate = rate + 1) begin
                apply_reset();
                check_idle("different_rates");
                
                LSB = 0;
                Mode = 2'b00;
                Rate = rate[2:0];
                
                // Load data
                check_load(9'b1_0011_1100, "different_rates");
                
                complete_transfer();
                check_idle("different_rates_after");
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 8: Verify no re-load during active transfer
    task test_no_reload_during_transfer();
        begin
            apply_reset();
            check_idle("no_reload_during_transfer");
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Start transfer
            DAV = 1;
            TD = 9'b1_0101_0101;
            @(posedge Clk);
            #1;
            
            // Verify SS is low (transfer active)
            if (SS !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] no_reload_during_transfer: SS should be low during transfer"); end
            end
            
            // Try to load new data during transfer
            DAV = 1;
            TD = 9'b0_1010_1010;
            @(posedge Clk);
            #1;
            
            // Verify MOSI still shows original data (not overwritten)
            if (MOSI !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] no_reload_during_transfer: MOSI should still be original data bit 1, got %b", MOSI); end
            end
            
            DAV = 0;
            complete_transfer();
            check_idle("no_reload_during_transfer_after");
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        DAV = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        TD = 9'b0;
        MISO = 0;
        
        // Run tests
        test_new_data_available();
        test_load_with_read_bit();
        test_load_with_write_bit();
        test_idle_without_data();
        test_lsb_first_load();
        test_different_modes();
        test_different_rates();
        test_no_reload_during_transfer();
        
        // All tests passed
        $display("PASS: [REQ_LOAD_AND_START]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_CLOCK_DIVIDER =====
module tb_REQ_CLOCK_DIVIDER;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, LSB, DAV, MISO;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Testbench control
    integer errors = 0;
    integer test_count = 0;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );
    
    // Task to initialize signals
    task initialize;
        begin
            Rst = 1;
            Clk = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 0;
            TD = 9'b0;
            MISO = 0;
            #(CLK_PERIOD*2);
            Rst = 0;
            #(CLK_PERIOD);
        end
    endtask
    
    // Task to wait for a specific number of clock edges
    task wait_clocks(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge Clk);
            end
        end
    endtask
    
    // Task to count SCK edges over a given number of system clocks
    // Uses edge detection by sampling SCK at posedge Clk only
    task count_sck_edges(input integer num_clocks, output integer edge_count);
        integer i;
        reg prev_sck;
        begin
            edge_count = 0;
            prev_sck = SCK;
            for (i = 0; i < num_clocks; i = i + 1) begin
                @(posedge Clk);
                #1; // Small delay to avoid race
                if (SCK !== prev_sck) begin
                    edge_count = edge_count + 1;
                end
                prev_sck = SCK;
            end
        end
    endtask
    
    // Task to start a transmission and wait for SS to go low
    task start_transmission(input [2:0] rate_val);
        begin
            // Reset and configure
            Rst = 1;
            #(CLK_PERIOD*2);
            Rst = 0;
            Rate = rate_val;
            Mode = 2'b00; // CPOL=0, CPHA=0
            LSB = 0;
            DAV = 0;
            #(CLK_PERIOD);
            
            // Start transmission
            DAV = 1;
            TD = 9'b101010101;
            #(CLK_PERIOD);
            DAV = 0;
            
            // Wait for SS to go low with timeout
            wait(SS == 0);
            #(CLK_PERIOD); // Allow module to settle
        end
    endtask
    
    // Test 1: rate_zero_reload - Verify counter reloads with rate 0
    task test_rate_zero_reload;
        integer sck_edges;
        begin
            $display("Testing rate_zero_reload...");
            start_transmission(3'b000);
            
            // Count SCK edges for 100 system clocks
            count_sck_edges(100, sck_edges);
            
            // With rate=0 (divide by 2), expect ~50 SCK edges in 100 clocks
            if (sck_edges < 40 || sck_edges > 60) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: Expected ~50 SCK edges in 100 clocks, got %0d", sck_edges); end
            end
            test_count = test_count + 1;
            $display("  rate_zero_reload passed");
        end
    endtask
    
    // Test 2: rate_max_reload - Verify counter reloads with max rate
    task test_rate_max_reload;
        integer sck_edges;
        begin
            $display("Testing rate_max_reload...");
            start_transmission(3'b111);
            
            // Count SCK edges for 100 system clocks
            count_sck_edges(100, sck_edges);
            
            // With rate=7 (divide by 128), expect ~1 SCK edge in 100 clocks
            if (sck_edges < 0 || sck_edges > 3) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: Expected ~1 SCK edge in 100 clocks, got %0d", sck_edges); end
            end
            test_count = test_count + 1;
            $display("  rate_max_reload passed");
        end
    endtask
    
    // Test 3: counter_decrementing - Verify counter decrements each clock when SS is low
    task test_counter_decrementing;
        integer sck_edges;
        begin
            $display("Testing counter_decrementing...");
            start_transmission(3'b001); // Divide by 4
            
            // Count SCK edges for 20 system clocks
            count_sck_edges(20, sck_edges);
            
            // With rate=1 (divide by 4), expect ~10 SCK edges in 20 clocks
            if (sck_edges < 6 || sck_edges > 14) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: Expected ~10 SCK edges in 20 clocks, got %0d", sck_edges); end
            end
            test_count = test_count + 1;
            $display("  counter_decrementing passed");
        end
    endtask
    
    // Test 4: counter_reached_zero - Verify CE asserted when counter reaches zero
    task test_counter_reached_zero;
        integer sck_edges;
        begin
            $display("Testing counter_reached_zero...");
            start_transmission(3'b000); // Divide by 2
            
            // Count SCK edges for 10 system clocks
            count_sck_edges(10, sck_edges);
            
            // With rate=0 (divide by 2), expect ~5 SCK edges in 10 clocks
            if (sck_edges < 3 || sck_edges > 7) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: Expected ~5 SCK edges in 10 clocks, got %0d", sck_edges); end
            end
            test_count = test_count + 1;
            $display("  counter_reached_zero passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        initialize();
        
        // Run all tests
        test_rate_zero_reload();
        test_rate_max_reload();
        test_counter_decrementing();
        test_counter_reached_zero();
        
        // All tests passed
        $display("PASS: [REQ_CLOCK_DIVIDER]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_SCK_GENERATION =====
module tb_REQ_SCK_GENERATION;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, LSB, DAV, MISO;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Testbench control
    integer error_count = 0;
    integer test_count = 0;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );
    
    // Task to reset DUT
    task reset_dut();
        begin
            Rst = 1;
            DAV = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            TD = 9'h000;
            MISO = 0;
            @(negedge Clk);
            Rst = 0;
            @(negedge Clk);
        end
    endtask
    
    // Task to check SCK idle level
    task check_sck_idle(input logic expected_level, input string scenario);
        begin
            @(negedge Clk);
            if (SCK !== expected_level) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] %s: SCK idle level mismatch. Expected %0b, got %0b", scenario, expected_level, SCK); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Task to check SCK toggle behavior
    task check_sck_toggle(input logic [1:0] mode, input logic [2:0] rate);
        logic prev_sck;
        integer toggle_count;
        integer expected_toggles;
        begin
            // Start transmission
            DAV = 1;
            TD = 9'h1FF; // All ones for easy tracking
            @(negedge Clk);
            DAV = 0;
            
            // Wait for SS to go low (start of transmission)
            wait(SS == 0);
            
            // Count SCK toggles for 8 bits
            toggle_count = 0;
            expected_toggles = 8;
            prev_sck = SCK;
            
            // Wait for transmission to complete (SS goes high)
            while (SS == 0) begin
                @(posedge Clk);
                if (SCK !== prev_sck) begin
                    toggle_count = toggle_count + 1;
                    prev_sck = SCK;
                end
            end
            
            if (toggle_count < expected_toggles) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] sck_toggle_event: Expected at least %0d SCK toggles, got %0d", expected_toggles, toggle_count); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Task to check OSR clock active (CE_OSR derived from SCK)
    task check_osr_clock_active(input logic [1:0] mode, input logic lsb_first);
        logic [7:0] expected_osr;
        integer bit_count;
        logic prev_sck;
        begin
            // Setup transmission
            LSB = lsb_first;
            DAV = 1;
            TD = 9'h0A5; // 1010_0101
            @(negedge Clk);
            DAV = 0;
            
            // Wait for SS low
            wait(SS == 0);
            
            // Check that OSR shifts correctly (indirectly verifies CE_OSR)
            expected_osr = 8'hA5;
            bit_count = 0;
            prev_sck = SCK;
            
            // Monitor MOSI during transmission
            while (SS == 0) begin
                @(posedge Clk);
                if (SCK !== prev_sck) begin
                    // SCK toggled - check if OSR shifted
                    if (bit_count < 8) begin
                        if (lsb_first) begin
                            // LSB-first: check LSB of expected_osr
                            if (MOSI !== expected_osr[0]) begin
                                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] osr_clock_active: MOSI bit %0d mismatch. Expected %0b, got %0b", 
                                       bit_count, expected_osr[0], MOSI); end
                            end
                            expected_osr = {1'b0, expected_osr[7:1]};
                        end else begin
                            // MSB-first: check MSB of expected_osr
                            if (MOSI !== expected_osr[7]) begin
                                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] osr_clock_active: MOSI bit %0d mismatch. Expected %0b, got %0b", 
                                       bit_count, expected_osr[7], MOSI); end
                            end
                            expected_osr = {expected_osr[6:0], 1'b0};
                        end
                        bit_count = bit_count + 1;
                    end
                    prev_sck = SCK;
                end
            end
            
            if (bit_count != 8) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] osr_clock_active: Expected 8 bits shifted, got %0d", bit_count); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 1: SCK idle level for all modes
    task test_sck_idle_level();
        begin
            // Mode 0: CPOL=0, CPHA=0 -> idle low
            reset_dut();
            Mode = 2'b00;
            @(negedge Clk);
            check_sck_idle(1'b0, "sck_idle_level");
            
            // Mode 1: CPOL=0, CPHA=1 -> idle low
            reset_dut();
            Mode = 2'b01;
            @(negedge Clk);
            check_sck_idle(1'b0, "sck_idle_level");
            
            // Mode 2: CPOL=1, CPHA=0 -> idle high
            reset_dut();
            Mode = 2'b10;
            @(negedge Clk);
            check_sck_idle(1'b1, "sck_idle_level");
            
            // Mode 3: CPOL=1, CPHA=1 -> idle high
            reset_dut();
            Mode = 2'b11;
            @(negedge Clk);
            check_sck_idle(1'b1, "sck_idle_level");
        end
    endtask
    
    // Test 2: SCK inverted idle level during transmission
    task test_sck_inverted_idle();
        begin
            // Mode 0: idle low, should toggle high during active phase
            reset_dut();
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'h0FF;
            @(negedge Clk);
            DAV = 0;
            
            wait(SS == 0);
            @(negedge Clk);
            if (SCK !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] sck_inverted_idle: SCK should be high during active phase for Mode 0"); end
            end
            test_count = test_count + 1;
            
            // Mode 2: idle high, should toggle low during active phase
            reset_dut();
            Mode = 2'b10;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'h0FF;
            @(negedge Clk);
            DAV = 0;
            
            wait(SS == 0);
            @(negedge Clk);
            if (SCK !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] sck_inverted_idle: SCK should be low during active phase for Mode 2"); end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: SCK toggle events with different rates
    task test_sck_toggle_event();
        begin
            // Test with different rates
            reset_dut();
            Mode = 2'b00;
            Rate = 3'b000; // Fastest rate
            check_sck_toggle(Mode, Rate);
            
            reset_dut();
            Mode = 2'b01;
            Rate = 3'b001;
            check_sck_toggle(Mode, Rate);
            
            reset_dut();
            Mode = 2'b10;
            Rate = 3'b010;
            check_sck_toggle(Mode, Rate);
            
            reset_dut();
            Mode = 2'b11;
            Rate = 3'b011;
            check_sck_toggle(Mode, Rate);
        end
    endtask
    
    // Test 4: OSR clock active (CE_OSR derived from SCK)
    task test_osr_clock_active();
        begin
            // Test MSB-first
            reset_dut();
            Mode = 2'b00;
            Rate = 3'b000;
            check_osr_clock_active(Mode, 0);
            
            // Test LSB-first
            reset_dut();
            Mode = 2'b00;
            Rate = 3'b000;
            check_osr_clock_active(Mode, 1);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Rst = 0;
        DAV = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        TD = 9'h000;
        MISO = 0;
        
        // Run tests
        test_sck_idle_level();
        test_sck_inverted_idle();
        test_sck_toggle_event();
        test_osr_clock_active();
        
        // Report results
        $display("PASS: [REQ_SCK_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_DATA_SHIFT_OUT =====
module tb_REQ_DATA_SHIFT_OUT;
    reg __req_done = 1'b0;
    // DUT signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE;
    logic [7:0] RD;
    logic SS, SCK, MOSI;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );
    
    // Task to reset DUT
    task reset_dut();
        begin
            Rst = 1;
            DAV = 0;
            TD = 9'b0;
            MISO = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to wait for SS to go low (start of transmission)
    task wait_for_ss_low();
        begin
            wait(SS == 0);
            #1;
        end
    endtask
    
    // Task to wait for SS to go high (end of transmission)
    task wait_for_ss_high();
        begin
            wait(SS == 1);
            #1;
        end
    endtask
    
    // Task to check MOSI during transmission
    // bit_index: 0-7 for data bits, 8 for TD[8] (first bit sent)
    // expected_bit: expected value on MOSI
    task check_mosi_bit(input integer bit_index, input logic expected_bit, input string scenario);
        begin
            // Wait for the appropriate clock edge based on mode
            // For Mode 0 (CPOL=0, CPHA=0), data is sampled on posedge SCK
            // MOSI is updated on posedge SCK, so sample after posedge
            @(posedge SCK);
            #2; // Small delay to allow output to settle
            if (MOSI !== expected_bit) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] %s: MOSI mismatch at bit %0d. Expected %b, got %b", 
                       scenario, bit_index, expected_bit, MOSI); end
            end
        end
    endtask
    
    // Task to check first bit (driven when SS goes low, before first SCK edge)
    task check_first_bit(input logic expected_bit, input string scenario);
        begin
            #2; // Small delay after SS goes low
            if (MOSI !== expected_bit) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] %s: MOSI mismatch at first bit. Expected %b, got %b", 
                       scenario, expected_bit, MOSI); end
            end
        end
    endtask
    
    // Test 1: LSB-first shift
    task test_lsb_first_shift();
        begin
            logic [8:0] test_data;
            integer i;
            
            $display("Starting LSB-first shift test");
            reset_dut();
            
            // Configure for LSB-first, Mode 0 (CPOL=0, CPHA=0)
            LSB = 1;
            Mode = 2'b00;
            Rate = 3'b001; // Slow enough to observe
            
            // Test data: 9'b101100101
            test_data = 9'b101100101;
            TD = test_data;
            DAV = 1;
            
            // Wait for transmission to start
            @(posedge Clk);
            #1;
            DAV = 0;
            
            wait_for_ss_low();
            
            // Check first bit (TD[0] for LSB-first) - driven when SS goes low
            check_first_bit(test_data[0], "lsb_first_shift");
            
            // Check remaining bits
            for (i = 1; i < 9; i++) begin
                check_mosi_bit(i, test_data[i], "lsb_first_shift");
            end
            
            wait_for_ss_high();
            $display("LSB-first shift test completed");
        end
    endtask
    
    // Test 2: MSB-first shift
    task test_msb_first_shift();
        begin
            logic [8:0] test_data;
            integer i;
            
            $display("Starting MSB-first shift test");
            reset_dut();
            
            // Configure for MSB-first, Mode 0
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Test data: 9'b110010101
            test_data = 9'b110010101;
            TD = test_data;
            DAV = 1;
            
            @(posedge Clk);
            #1;
            DAV = 0;
            
            wait_for_ss_low();
            
            // Check first bit (TD[8] for MSB-first) - driven when SS goes low
            check_first_bit(test_data[8], "msb_first_shift");
            
            // Check remaining bits
            for (i = 1; i < 9; i++) begin
                check_mosi_bit(i, test_data[8-i], "msb_first_shift");
            end
            
            wait_for_ss_high();
            $display("MSB-first shift test completed");
        end
    endtask
    
    // Test 3: MOSI LSB output with specific pattern
    task test_mosi_lsb_output();
        begin
            logic [8:0] test_data;
            integer i;
            
            $display("Starting MOSI LSB output test");
            reset_dut();
            
            LSB = 1;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Test pattern: 9'b101010101
            test_data = 9'b101010101;
            TD = test_data;
            DAV = 1;
            
            @(posedge Clk);
            #1;
            DAV = 0;
            
            wait_for_ss_low();
            
            // Check first bit
            check_first_bit(test_data[0], "mosi_lsb_output");
            
            // Check remaining bits in LSB order
            for (i = 1; i < 9; i++) begin
                check_mosi_bit(i, test_data[i], "mosi_lsb_output");
            end
            
            wait_for_ss_high();
            $display("MOSI LSB output test completed");
        end
    endtask
    
    // Test 4: MOSI MSB output with specific pattern
    task test_mosi_msb_output();
        begin
            logic [8:0] test_data;
            integer i;
            
            $display("Starting MOSI MSB output test");
            reset_dut();
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // Test pattern: 9'b011001100
            test_data = 9'b011001100;
            TD = test_data;
            DAV = 1;
            
            @(posedge Clk);
            #1;
            DAV = 0;
            
            wait_for_ss_low();
            
            // Check first bit
            check_first_bit(test_data[8], "mosi_msb_output");
            
            // Check remaining bits in MSB order
            for (i = 1; i < 9; i++) begin
                check_mosi_bit(i, test_data[8-i], "mosi_msb_output");
            end
            
            wait_for_ss_high();
            $display("MOSI MSB output test completed");
        end
    endtask
    
    // Test 5: MOSI LSB zero pattern
    task test_mosi_lsb_zero();
        begin
            logic [8:0] test_data;
            integer i;
            
            $display("Starting MOSI LSB zero test");
            reset_dut();
            
            LSB = 1;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // All zeros
            test_data = 9'b000000000;
            TD = test_data;
            DAV = 1;
            
            @(posedge Clk);
            #1;
            DAV = 0;
            
            wait_for_ss_low();
            
            // Check first bit
            check_first_bit(1'b0, "mosi_lsb_zero");
            
            // Check all remaining bits are zero
            for (i = 1; i < 9; i++) begin
                check_mosi_bit(i, 1'b0, "mosi_lsb_zero");
            end
            
            wait_for_ss_high();
            $display("MOSI LSB zero test completed");
        end
    endtask
    
    // Test 6: MOSI MSB zero pattern
    task test_mosi_msb_zero();
        begin
            logic [8:0] test_data;
            integer i;
            
            $display("Starting MOSI MSB zero test");
            reset_dut();
            
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            
            // All zeros
            test_data = 9'b000000000;
            TD = test_data;
            DAV = 1;
            
            @(posedge Clk);
            #1;
            DAV = 0;
            
            wait_for_ss_low();
            
            // Check first bit
            check_first_bit(1'b0, "mosi_msb_zero");
            
            // Check all remaining bits are zero
            for (i = 1; i < 9; i++) begin
                check_mosi_bit(i, 1'b0, "mosi_msb_zero");
            end
            
            wait_for_ss_high();
            $display("MOSI MSB zero test completed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 0;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        
        // Run all tests
        test_lsb_first_shift();
        test_msb_first_shift();
        test_mosi_lsb_output();
        test_mosi_msb_output();
        test_mosi_lsb_zero();
        test_mosi_msb_zero();
        
        // All tests passed
        $display("PASS: [REQ_DATA_SHIFT_OUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_DATA_SHIFT_IN =====
module tb_REQ_DATA_SHIFT_IN;
    reg __req_done = 1'b0;
    // DUT signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE;
    logic [7:0] RD;
    logic SS, SCK, MOSI;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );
    
    // Test control
    integer errors = 0;
    
    // Task to reset DUT
    task reset_dut();
        Rst = 1;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        @(negedge Clk);
        Rst = 0;
        @(negedge Clk);
    endtask
    
    // Task to wait for a specific number of clock cycles
    task wait_cycles(input int cycles);
        repeat(cycles) @(negedge Clk);
    endtask
    
    // Task to perform one SPI transfer and capture MISO data
    // mode: SPI mode, lsb: LSB-first flag, miso_data: data to drive on MISO
    // expected_rd: expected received data
    task spi_transfer(input [1:0] mode, input lsb, input [7:0] miso_data, input [7:0] expected_rd);
        // Configure
        Mode = mode;
        LSB = lsb;
        Rate = 3'b000; // fastest rate for test
        DAV = 1;
        TD = 9'b0; // don't care for shift-in test
        MISO = 0;
        
        // Start transfer
        @(negedge Clk);
        DAV = 0;
        
        // Wait for transfer to complete (8 bits + overhead)
        // We'll wait for FWE to assert
        wait(FWE == 1);
        @(negedge Clk);
        
        // Check received data
        if (RD !== expected_rd) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD mismatch: expected %02h, got %02h (mode=%02b, lsb=%0b)", expected_rd, RD, mode, lsb); end
        end
        
        // Wait for FWE to deassert
        wait(FWE == 0);
        @(negedge Clk);
    endtask
    
    // Task to drive MISO bits with proper timing
    // Drives MISO on the opposite edge of SCK from where DUT samples
    // For mode 0 (CPOL=0, CPHA=0), DUT samples on posedge SCK, so drive on negedge
    task drive_miso_bits(input [7:0] pattern, input lsb_first);
        if (lsb_first) begin
            for (int i = 0; i < 8; i++) begin
                // Wait for negedge SCK to drive MISO
                @(negedge SCK);
                MISO = pattern[i];
                // Wait for posedge SCK (DUT samples here)
                @(posedge SCK);
            end
        end else begin
            for (int i = 7; i >= 0; i--) begin
                @(negedge SCK);
                MISO = pattern[i];
                @(posedge SCK);
            end
        end
    endtask
    
    // Test 1: LSB-first capture with alternating bits
    task test_lsb_first_capture();
        $display("  Testing LSB-first capture...");
        
        // Test with pattern 0xA5 (10100101) - LSB first means bit0 first
        // MISO sequence: 1,0,1,0,0,1,0,1 (LSB first)
        // Expected RD: 0xA5
        begin
            logic [7:0] miso_pattern = 8'b10100101; // LSB first order
            logic [7:0] expected = 8'b10100101; // same as pattern for LSB-first
            
            // Drive MISO sequence manually
            Mode = 2'b00; // CPOL=0, CPHA=0
            LSB = 1;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            // Wait for SS to go low (transfer start)
            wait(SS == 0);
            
            // Drive MISO bits LSB first
            drive_miso_bits(miso_pattern, 1);
            
            // Wait for transfer complete
            wait(FWE == 1);
            @(negedge Clk);
            
            if (RD !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first capture mismatch: expected %02h, got %02h", expected, RD); end
            end
            
            wait(FWE == 0);
            @(negedge Clk);
        end
    endtask
    
    // Test 2: MSB-first capture with alternating bits
    task test_msb_first_capture();
        $display("  Testing MSB-first capture...");
        
        // Test with pattern 0xA5 (10100101) - MSB first means bit7 first
        // MISO sequence: 1,0,1,0,0,1,0,1 (MSB first)
        // Expected RD: 0xA5
        begin
            logic [7:0] miso_pattern = 8'b10100101; // MSB first order
            logic [7:0] expected = 8'b10100101;
            
            Mode = 2'b00;
            LSB = 0;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait(SS == 0);
            
            // Drive MISO bits MSB first
            drive_miso_bits(miso_pattern, 0);
            
            wait(FWE == 1);
            @(negedge Clk);
            
            if (RD !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first capture mismatch: expected %02h, got %02h", expected, RD); end
            end
            
            wait(FWE == 0);
            @(negedge Clk);
        end
    endtask
    
    // Test 3: MISO captured high (all ones)
    task test_miso_captured_high();
        $display("  Testing MISO captured high...");
        
        // All ones pattern
        begin
            logic [7:0] expected = 8'hFF;
            
            Mode = 2'b00;
            LSB = 0;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait(SS == 0);
            
            // Drive MISO high for all bits
            drive_miso_bits(8'hFF, 0);
            
            wait(FWE == 1);
            @(negedge Clk);
            
            if (RD !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO high capture mismatch: expected %02h, got %02h", expected, RD); end
            end
            
            wait(FWE == 0);
            @(negedge Clk);
        end
    endtask
    
    // Test 4: MISO captured low (all zeros)
    task test_miso_captured_low();
        $display("  Testing MISO captured low...");
        
        // All zeros pattern
        begin
            logic [7:0] expected = 8'h00;
            
            Mode = 2'b00;
            LSB = 0;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait(SS == 0);
            
            // Drive MISO low for all bits
            drive_miso_bits(8'h00, 0);
            
            wait(FWE == 1);
            @(negedge Clk);
            
            if (RD !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO low capture mismatch: expected %02h, got %02h", expected, RD); end
            end
            
            wait(FWE == 0);
            @(negedge Clk);
        end
    endtask
    
    // Test 5: LSB-first with specific pattern
    task test_lsb_first_pattern();
        $display("  Testing LSB-first with pattern 0x5A...");
        
        // Pattern 0x5A (01011010) - LSB first means bit0 first
        // MISO sequence: 0,1,0,1,1,0,1,0 (LSB first)
        // Expected RD: 0x5A
        begin
            logic [7:0] miso_pattern = 8'b01011010;
            logic [7:0] expected = 8'b01011010;
            
            Mode = 2'b00;
            LSB = 1;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait(SS == 0);
            
            drive_miso_bits(miso_pattern, 1);
            
            wait(FWE == 1);
            @(negedge Clk);
            
            if (RD !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first pattern mismatch: expected %02h, got %02h", expected, RD); end
            end
            
            wait(FWE == 0);
            @(negedge Clk);
        end
    endtask
    
    // Test 6: MSB-first with specific pattern
    task test_msb_first_pattern();
        $display("  Testing MSB-first with pattern 0x5A...");
        
        // Pattern 0x5A (01011010) - MSB first means bit7 first
        // MISO sequence: 0,1,0,1,1,0,1,0 (MSB first)
        // Expected RD: 0x5A
        begin
            logic [7:0] miso_pattern = 8'b01011010;
            logic [7:0] expected = 8'b01011010;
            
            Mode = 2'b00;
            LSB = 0;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait(SS == 0);
            
            drive_miso_bits(miso_pattern, 0);
            
            wait(FWE == 1);
            @(negedge Clk);
            
            if (RD !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first pattern mismatch: expected %02h, got %02h", expected, RD); end
            end
            
            wait(FWE == 0);
            @(negedge Clk);
        end
    endtask
    
    // Test 7: Different SPI modes
    task test_spi_modes();
        $display("  Testing different SPI modes...");
        
        // Test mode 1 (CPOL=0, CPHA=1)
        begin
            logic [7:0] miso_pattern = 8'b11001100;
            logic [7:0] expected = 8'b11001100;
            
            Mode = 2'b01;
            LSB = 0;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait(SS == 0);
            
            // For mode 1, DUT samples on negedge SCK, so drive on posedge
            for (int i = 7; i >= 0; i--) begin
                @(posedge SCK);
                MISO = miso_pattern[i];
                @(negedge SCK);
            end
            
            wait(FWE == 1);
            @(negedge Clk);
            
            if (RD !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Mode 1 capture mismatch: expected %02h, got %02h", expected, RD); end
            end
            
            wait(FWE == 0);
            @(negedge Clk);
        end
        
        // Test mode 2 (CPOL=1, CPHA=0)
        begin
            logic [7:0] miso_pattern = 8'b10101010;
            logic [7:0] expected = 8'b10101010;
            
            Mode = 2'b10;
            LSB = 0;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait(SS == 0);
            
            // For mode 2, DUT samples on negedge SCK, so drive on posedge
            for (int i = 7; i >= 0; i--) begin
                @(posedge SCK);
                MISO = miso_pattern[i];
                @(negedge SCK);
            end
            
            wait(FWE == 1);
            @(negedge Clk);
            
            if (RD !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Mode 2 capture mismatch: expected %02h, got %02h", expected, RD); end
            end
            
            wait(FWE == 0);
            @(negedge Clk);
        end
        
        // Test mode 3 (CPOL=1, CPHA=1)
        begin
            logic [7:0] miso_pattern = 8'b01010101;
            logic [7:0] expected = 8'b01010101;
            
            Mode = 2'b11;
            LSB = 0;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait(SS == 0);
            
            // For mode 3, DUT samples on posedge SCK, so drive on negedge
            for (int i = 7; i >= 0; i--) begin
                @(negedge SCK);
                MISO = miso_pattern[i];
                @(posedge SCK);
            end
            
            wait(FWE == 1);
            @(negedge Clk);
            
            if (RD !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Mode 3 capture mismatch: expected %02h, got %02h", expected, RD); end
            end
            
            wait(FWE == 0);
            @(negedge Clk);
        end
    endtask
    
    // Test 8: Different rates
    task test_rates();
        $display("  Testing different rates...");
        
        // Test rate 1
        begin
            logic [7:0] miso_pattern = 8'b11110000;
            logic [7:0] expected = 8'b11110000;
            
            Mode = 2'b00;
            LSB = 0;
            Rate = 3'b001;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait(SS == 0);
            
            // For mode 0, DUT samples on posedge SCK, so drive on negedge
            for (int i = 7; i >= 0; i--) begin
                @(negedge SCK);
                MISO = miso_pattern[i];
                @(posedge SCK);
            end
            
            wait(FWE == 1);
            @(negedge Clk);
            
            if (RD !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Rate 1 capture mismatch: expected %02h, got %02h", expected, RD); end
            end
            
            wait(FWE == 0);
            @(negedge Clk);
        end
        
        // Test rate 7 (max)
        begin
            logic [7:0] miso_pattern = 8'b00001111;
            logic [7:0] expected = 8'b00001111;
            
            Mode = 2'b00;
            LSB = 0;
            Rate = 3'b111;
            DAV = 1;
            TD = 9'b0;
            
            @(negedge Clk);
            DAV = 0;
            
            wait(SS == 0);
            
            // For mode 0, DUT samples on posedge SCK, so drive on negedge
            for (int i = 7; i >= 0; i--) begin
                @(negedge SCK);
                MISO = miso_pattern[i];
                @(posedge SCK);
            end
            
            wait(FWE == 1);
            @(negedge Clk);
            
            if (RD !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Rate 7 capture mismatch: expected %02h, got %02h", expected, RD); end
            end
            
            wait(FWE == 0);
            @(negedge Clk);
        end
    endtask
    
    // Test 9: Random patterns
    task test_random_patterns();
        $display("  Testing random patterns...");
        
        for (int test = 0; test < 5; test++) begin
            logic [7:0] pattern;
            logic [7:0] expected;
            
            // Generate random pattern
            pattern = $urandom;
            expected = pattern;
            
            // Test LSB-first
            begin
                Mode = 2'b00;
                LSB = 1;
                Rate = 3'b000;
                DAV = 1;
                TD = 9'b0;
                
                @(negedge Clk);
                DAV = 0;
                
                wait(SS == 0);
                
                drive_miso_bits(pattern, 1);
                
                wait(FWE == 1);
                @(negedge Clk);
                
                if (RD !== expected) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Random LSB-first capture mismatch: expected %02h, got %02h", expected, RD); end
                end
                
                wait(FWE == 0);
                @(negedge Clk);
            end
            
            // Test MSB-first
            begin
                Mode = 2'b00;
                LSB = 0;
                Rate = 3'b000;
                DAV = 1;
                TD = 9'b0;
                
                @(negedge Clk);
                DAV = 0;
                
                wait(SS == 0);
                
                drive_miso_bits(pattern, 0);
                
                wait(FWE == 1);
                @(negedge Clk);
                
                if (RD !== expected) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Random MSB-first capture mismatch: expected %02h, got %02h", expected, RD); end
                end
                
                wait(FWE == 0);
                @(negedge Clk);
            end
        end
    endtask
    
    // Initial block to run tests
    initial begin
        // Initialize clock
        Clk = 0;
        
        // Reset DUT
        reset_dut();
        
        $display("Starting REQ_DATA_SHIFT_IN tests...");
        
        // Run all tests
        test_lsb_first_capture();
        test_msb_first_capture();
        test_miso_captured_high();
        test_miso_captured_low();
        test_lsb_first_pattern();
        test_msb_first_pattern();
        test_spi_modes();
        test_rates();
        test_random_patterns();
        
        // All tests passed
        $display("PASS: [REQ_DATA_SHIFT_IN]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_BIT_COUNTING =====
module tb_REQ_BIT_COUNTING;
    reg __req_done = 1'b0;
    // DUT signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE, SS, SCK, MOSI;
    logic [7:0] RD;

    // Testbench control
    integer test_id = 0;
    integer timeout_count = 0;

    // Clock generation
    localparam CLK_PERIOD = 10;
    initial Clk = 0;
    always #(CLK_PERIOD/2) Clk = ~Clk;

    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );

    // Task to apply reset
    task apply_reset();
        Rst = 1;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        @(posedge Clk);
        #1;
        Rst = 0;
        @(posedge Clk);
        #1;
    endtask

    // Task to start a transfer
    task start_transfer(input logic lsb_val, input logic [1:0] mode_val, 
                       input logic [2:0] rate_val, input logic [8:0] td_val);
        LSB = lsb_val;
        Mode = mode_val;
        Rate = rate_val;
        TD = td_val;
        DAV = 1;
        @(posedge Clk);
        #1;
        DAV = 0;
    endtask

    // Task to wait for FWE with timeout
    task wait_for_fwe(input int max_cycles);
        timeout_count = 0;
        while (FWE !== 1 && timeout_count < max_cycles) begin
            @(posedge Clk);
            #1;
            timeout_count++;
        end
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] FWE not asserted within %0d cycles", max_cycles); end
        end
    endtask

    // Task to wait for SS low (transfer start)
    task wait_for_ss_low(input int max_cycles);
        timeout_count = 0;
        while (SS !== 0 && timeout_count < max_cycles) begin
            @(posedge Clk);
            #1;
            timeout_count++;
        end
        if (SS !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] SS not low within %0d cycles", max_cycles); end
        end
    endtask

    // Task to verify MOSI bit at a specific position
    task check_mosi_bit(input logic expected_bit, input string bit_desc);
        #1;
        if (MOSI !== expected_bit) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] %s: expected %0b, got %0b", 
                   bit_desc, expected_bit, MOSI); end
        end
    endtask

    // Test 1: bit_counter_reset - Verify counter resets to 7 on new transfer
    task test_bit_counter_reset();
        test_id = 1;
        $display("Test %0d: bit_counter_reset", test_id);
        apply_reset();
        
        // Start a transfer
        start_transfer(0, 2'b00, 3'b000, 9'b10101010_1);
        
        // Verify SS goes low (transfer active)
        wait_for_ss_low(10);
        
        // Wait for transfer completion (generous timeout)
        wait_for_fwe(100);
        
        // Start another transfer immediately - counter should reset
        start_transfer(0, 2'b00, 3'b000, 9'b11001100_0);
        wait_for_ss_low(10);
        
        // Verify second transfer completes (counter reset worked)
        wait_for_fwe(100);
    endtask

    // Test 2: bit_counter_decrement - Verify counter decrements properly
    task test_bit_counter_decrement();
        test_id = 2;
        $display("Test %0d: bit_counter_decrement", test_id);
        apply_reset();
        
        // Start transfer with MSB-first, mode 0
        start_transfer(0, 2'b00, 3'b001, 9'b10000000_0);
        wait_for_ss_low(10);
        
        // Wait for first bit to appear (poll for MOSI change)
        timeout_count = 0;
        while (MOSI !== 1 && timeout_count < 50) begin
            @(posedge Clk);
            #1;
            timeout_count++;
        end
        check_mosi_bit(1, "First bit (MSB)");
        
        // Wait for second bit (should be 0)
        timeout_count = 0;
        while (MOSI !== 0 && timeout_count < 50) begin
            @(posedge Clk);
            #1;
            timeout_count++;
        end
        check_mosi_bit(0, "Second bit");
        
        // Wait for third bit (should be 0)
        timeout_count = 0;
        while (MOSI !== 0 && timeout_count < 50) begin
            @(posedge Clk);
            #1;
            timeout_count++;
        end
        check_mosi_bit(0, "Third bit");
        
        // Complete the transfer
        wait_for_fwe(100);
    endtask

    // Test 3: terminal_count_reached - Verify TC_BitCnt behavior
    task test_terminal_count_reached();
        test_id = 3;
        $display("Test %0d: terminal_count_reached", test_id);
        apply_reset();
        
        // Start transfer with LSB-first
        start_transfer(1, 2'b00, 3'b000, 9'b00000001_0);
        wait_for_ss_low(10);
        
        // LSB first: TD[0] should appear first
        timeout_count = 0;
        while (MOSI !== 1 && timeout_count < 50) begin
            @(posedge Clk);
            #1;
            timeout_count++;
        end
        check_mosi_bit(1, "LSB first bit");
        
        // Wait for transfer completion
        wait_for_fwe(100);
        
        // FRE should be asserted at frame end
        if (FRE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] FRE not asserted at frame end"); end
        end
        
        // Verify RD contains received data (MISO was 0)
        if (RD !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] RD not correct after transfer"); end
        end
    endtask

    // Test 4: Verify counter reset on terminal count (continuous transfers)
    task test_counter_reset_on_terminal();
        test_id = 4;
        $display("Test %0d: counter_reset_on_terminal", test_id);
        apply_reset();
        
        // Start first transfer
        start_transfer(0, 2'b00, 3'b000, 9'b11110000_0);
        wait_for_ss_low(10);
        wait_for_fwe(100);
        
        // Start second transfer immediately - counter should reset from terminal count
        start_transfer(0, 2'b00, 3'b000, 9'b00001111_0);
        wait_for_ss_low(10);
        
        // Complete second transfer
        wait_for_fwe(100);
    endtask

    // Test 5: Verify bit counter with different rates
    task test_bit_counter_rates();
        test_id = 5;
        $display("Test %0d: bit_counter_rates", test_id);
        apply_reset();
        
        // Test with Rate=2
        start_transfer(0, 2'b00, 3'b010, 9'b10101010_0);
        wait_for_ss_low(10);
        
        // Wait for first bit
        timeout_count = 0;
        while (MOSI !== 1 && timeout_count < 100) begin
            @(posedge Clk);
            #1;
            timeout_count++;
        end
        check_mosi_bit(1, "Rate=2 first bit");
        
        // Complete transfer
        wait_for_fwe(200);
        
        // Test with Rate=7 (max rate)
        start_transfer(0, 2'b00, 3'b111, 9'b01010101_0);
        wait_for_ss_low(10);
        
        // Wait for first bit
        timeout_count = 0;
        while (MOSI !== 0 && timeout_count < 100) begin
            @(posedge Clk);
            #1;
            timeout_count++;
        end
        check_mosi_bit(0, "Rate=7 first bit");
        
        wait_for_fwe(200);
    endtask

    // Test 6: Verify counter with different SPI modes
    task test_bit_counter_modes();
        test_id = 6;
        $display("Test %0d: bit_counter_modes", test_id);
        apply_reset();
        
        // Test Mode=1 (CPHA=1)
        start_transfer(0, 2'b01, 3'b000, 9'b11001100_0);
        wait_for_ss_low(10);
        wait_for_fwe(100);
        
        // Test Mode=2 (CPOL=1)
        start_transfer(0, 2'b10, 3'b000, 9'b00110011_0);
        wait_for_ss_low(10);
        wait_for_fwe(100);
        
        // Test Mode=3 (CPOL=1, CPHA=1)
        start_transfer(0, 2'b11, 3'b000, 9'b11100011_0);
        wait_for_ss_low(10);
        wait_for_fwe(100);
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_BIT_COUNTING tests");
        
        // Run all tests
        test_bit_counter_reset();
        test_bit_counter_decrement();
        test_terminal_count_reached();
        test_counter_reset_on_terminal();
        test_bit_counter_rates();
        test_bit_counter_modes();
        
        // All tests passed
        $display("PASS: [REQ_BIT_COUNTING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #200000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_FRAME_COMPLETION =====
module tb_REQ_FRAME_COMPLETION;
    reg __req_done = 1'b0;
    // DUT signals
    reg Rst, Clk, LSB, DAV;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    reg MISO;
    wire FRE, FWE;
    wire [7:0] RD;
    wire SS, SCK, MOSI;
    
    // Testbench control
    integer test_count = 0;
    integer sck_edges;
    reg fre_seen;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );
    
    // Task to reset DUT
    task reset_dut();
        begin
            Rst = 1;
            Clk = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 0;
            TD = 9'b0;
            MISO = 0;
            #(CLK_PERIOD);
            Rst = 0;
            #(CLK_PERIOD);
        end
    endtask
    
    // Task to wait for SS to go low (start of frame)
    task wait_for_ss_low();
        integer wait_count;
        begin
            wait_count = 0;
            while (SS !== 0 && wait_count < 100) begin
                @(posedge Clk);
                wait_count = wait_count + 1;
            end
            if (wait_count >= 100) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS never asserted low"); end
            end
        end
    endtask
    
    // Task to wait for frame completion and check FRE
    task check_frame_completion();
        integer wait_count;
        begin
            // Count SCK edges to detect 8-bit frame completion
            sck_edges = 0;
            fre_seen = 0;
            wait_count = 0;
            
            // Wait for frame completion (8 SCK edges for 8 bits)
            while (sck_edges < 8 && wait_count < 200) begin
                @(posedge SCK);
                sck_edges = sck_edges + 1;
                // Check FRE at each SCK edge
                #1;
                if (FRE === 1) begin
                    fre_seen = 1;
                end
                wait_count = wait_count + 1;
            end
            
            if (wait_count >= 200) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame did not complete within expected time"); end
            end
            
            // Check FRE was asserted during frame completion
            if (!fre_seen) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted during frame completion"); end
            end
        end
    endtask
    
    // Task to check SS deassertion after frame
    task check_ss_deasserted();
        integer wait_count;
        begin
            wait_count = 0;
            while (SS !== 1 && wait_count < 50) begin
                @(posedge Clk);
                wait_count = wait_count + 1;
            end
            if (wait_count >= 50) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame"); end
            end
        end
    endtask
    
    // Task to check FWE assertion
    task check_fwe_asserted();
        integer wait_count;
        begin
            wait_count = 0;
            while (FWE !== 1 && wait_count < 50) begin
                @(posedge Clk);
                wait_count = wait_count + 1;
            end
            if (wait_count >= 50) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE not asserted after frame"); end
            end
        end
    endtask
    
    // Test 1: frame_complete_with_data
    task test_frame_complete_with_data();
        begin
            $display("Starting test: frame_complete_with_data");
            reset_dut();
            
            // Configure for MSB-first, Mode 0, slow rate
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            DAV = 1;
            TD = 9'b1_10101010; // 9-bit data with read/write bit
            MISO = 1; // Provide some data on MISO
            
            // Start frame
            @(posedge Clk);
            #1;
            
            // Wait for SS to go low
            wait_for_ss_low();
            
            // Check frame completion and FRE
            check_frame_completion();
            
            // Check SS deasserted
            check_ss_deasserted();
            
            // Check FWE asserted
            check_fwe_asserted();
            
            test_count = test_count + 1;
            $display("Test frame_complete_with_data passed");
        end
    endtask
    
    // Test 2: frame_complete_no_data
    task test_frame_complete_no_data();
        begin
            $display("Starting test: frame_complete_no_data");
            reset_dut();
            
            // Configure for MSB-first, Mode 0, slow rate
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            DAV = 0; // No data available
            TD = 9'b0;
            MISO = 0;
            
            // Start frame
            @(posedge Clk);
            #1;
            
            // Wait for SS to go low (frame should still start)
            wait_for_ss_low();
            
            // Check frame completion and FRE
            check_frame_completion();
            
            // Check SS deasserted
            check_ss_deasserted();
            
            // Check FWE asserted
            check_fwe_asserted();
            
            test_count = test_count + 1;
            $display("Test frame_complete_no_data passed");
        end
    endtask
    
    // Test 3: ss_deasserted
    task test_ss_deasserted();
        begin
            $display("Starting test: ss_deasserted");
            reset_dut();
            
            // Configure for MSB-first, Mode 0, slow rate
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            DAV = 1;
            TD = 9'b1_01010101;
            MISO = 0;
            
            // Start frame
            @(posedge Clk);
            #1;
            
            // Wait for SS to go low
            wait_for_ss_low();
            
            // Check frame completion and FRE
            check_frame_completion();
            
            // Check SS deasserted
            check_ss_deasserted();
            
            // Verify SS remains high after frame
            #(CLK_PERIOD);
            if (SS !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not staying high after frame"); end
            end
            
            test_count = test_count + 1;
            $display("Test ss_deasserted passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        
        // Run tests
        test_frame_complete_with_data();
        test_frame_complete_no_data();
        test_ss_deasserted();
        
        // All tests passed
        $display("PASS: [REQ_FRAME_COMPLETION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_FIFO_WRITE_ENABLE =====
module tb_REQ_FIFO_WRITE_ENABLE;
    reg __req_done = 1'b0;
    // DUT signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE;
    logic [7:0] RD;
    logic SS, SCK, MOSI;
    
    // Testbench control
    int test_count = 0;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );
    
    // Task to reset DUT
    task reset_dut;
        Rst = 1;
        DAV = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b001;
        TD = 9'b0;
        MISO = 0;
        @(negedge Clk);
        @(negedge Clk);
        Rst = 0;
        @(negedge Clk);
        @(negedge Clk);
    endtask
    
    // Task to start transmission with proper DAV timing
    task start_transmission;
        input [8:0] data;
        input [1:0] mode;
        input [2:0] rate;
        input lsb;
        
        TD = data;
        Mode = mode;
        Rate = rate;
        LSB = lsb;
        DAV = 1;
        
        // Hold DAV until SS goes low (DUT acknowledges load)
        @(negedge Clk);
        while (SS !== 0) begin
            @(negedge Clk);
        end
        DAV = 0;
        @(negedge Clk);
    endtask
    
    // Task to wait for FWE assertion with proper timeout
    task wait_for_fwe;
        int wait_count;
        wait_count = 0;
        while (FWE !== 1) begin
            @(negedge Clk);
            wait_count++;
            if (wait_count > 5000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE never asserted"); end
            end
        end
    endtask
    
    // Task to verify FWE not asserted during transmission
    task check_fwe_not_asserted;
        int check_count;
        check_count = 0;
        while (SS === 0 && FWE !== 1) begin
            @(negedge Clk);
            check_count++;
            if (check_count > 5000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] SS stuck low"); end
            end
        end
        if (FWE === 1) begin
            $display("PASS: [REQ_FIFO_WRITE_ENABLE] FWE asserted at end of frame");
        end else begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not asserted when expected"); end
        end
    endtask
    
    // Test 1: fifo_write_ready - FWE asserted after full byte received
    task test_fifo_write_ready;
        reset_dut();
        start_transmission(9'b0_10101010, 2'b00, 3'b001, 0);
        
        // Check FWE not asserted early
        if (FWE === 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted before frame complete"); end
        end
        
        wait_for_fwe();
        
        // Check FWE is high
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not high after frame"); end
        end
        
        // Check RD has received data (MISO was 0, so RD should be 0)
        if (RD !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] RD incorrect, got %h", RD); end
        end
        
        // Check SS returned high
        if (SS !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] SS not high after frame"); end
        end
        
        $display("PASS: [REQ_FIFO_WRITE_ENABLE] fifo_write_ready test completed");
        test_count++;
    endtask
    
    // Test 2: fifo_write_not_ready - FWE not asserted before full byte
    task test_fifo_write_not_ready;
        reset_dut();
        start_transmission(9'b0_10101010, 2'b00, 3'b001, 0);
        
        // Check FWE is not asserted immediately after DAV
        if (FWE === 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted before frame complete"); end
        end
        
        // Check FWE not asserted during transmission (while SS is low)
        repeat (4) @(negedge Clk);
        if (FWE === 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted during transmission"); end
        end
        
        // Now wait for FWE to be asserted (frame complete)
        wait_for_fwe();
        
        // Verify FWE is high
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not high after frame"); end
        end
        
        $display("PASS: [REQ_FIFO_WRITE_ENABLE] fifo_write_not_ready test completed");
        test_count++;
    endtask
    
    // Test 3: FWE with LSB first
    task test_fifo_write_lsb;
        reset_dut();
        start_transmission(9'b1_11001100, 2'b01, 3'b010, 1);
        
        // Check FWE not asserted early
        if (FWE === 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted early in LSB mode"); end
        end
        
        wait_for_fwe();
        
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not high in LSB mode"); end
        end
        
        $display("PASS: [REQ_FIFO_WRITE_ENABLE] fifo_write_lsb test completed");
        test_count++;
    endtask
    
    // Test 4: FWE with different SPI modes
    task test_fifo_write_modes;
        for (int mode = 0; mode < 4; mode++) begin
            reset_dut();
            start_transmission(9'b0_10101010, mode[1:0], 3'b001, 0);
            
            // Check FWE not asserted early
            if (FWE === 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted early in mode %0d", mode); end
            end
            
            wait_for_fwe();
            
            if (FWE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not high in mode %0d", mode); end
            end
            
            $display("PASS: [REQ_FIFO_WRITE_ENABLE] mode %0d test completed", mode);
            test_count++;
        end
    endtask
    
    // Test 5: FWE with different rates
    task test_fifo_write_rates;
        for (int rate = 0; rate < 8; rate++) begin
            reset_dut();
            start_transmission(9'b0_10101010, 2'b00, rate[2:0], 0);
            
            // Check FWE not asserted early
            if (FWE === 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted early with rate %0d", rate); end
            end
            
            wait_for_fwe();
            
            if (FWE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not high with rate %0d", rate); end
            end
            
            $display("PASS: [REQ_FIFO_WRITE_ENABLE] rate %0d test completed", rate);
            test_count++;
        end
    endtask
    
    // Test 6: FWE with MISO data
    task test_fifo_write_miso;
        reset_dut();
        
        // Start transmission with fork to drive MISO
        TD = 9'b0_10101010;
        Mode = 2'b00;
        Rate = 3'b001;
        LSB = 0;
        DAV = 1;
        
        // Drive MISO with data during transmission
        fork
            begin
                int bit_count = 0;
                while (SS === 0) begin
                    @(negedge Clk);
                    if (SCK === 1) begin
                        MISO = (bit_count % 2 == 0) ? 1'b1 : 1'b0;
                        bit_count++;
                    end
                end
            end
        join_none
        
        @(negedge Clk);
        while (SS !== 0) begin
            @(negedge Clk);
        end
        DAV = 0;
        @(negedge Clk);
        
        wait_for_fwe();
        
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not high with MISO data"); end
        end
        
        // Check RD has some data (not all zeros)
        if (RD === 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] RD should have data from MISO"); end
        end
        
        $display("PASS: [REQ_FIFO_WRITE_ENABLE] fifo_write_miso test completed");
        test_count++;
    endtask
    
    // Test 7: FWE not asserted when DAV is low
    task test_fifo_write_no_dav;
        reset_dut();
        DAV = 0; // No data available
        
        // Wait some clocks
        repeat (10) @(negedge Clk);
        
        // FWE should not be asserted
        if (FWE === 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted without DAV"); end
        end
        
        $display("PASS: [REQ_FIFO_WRITE_ENABLE] fifo_write_no_dav test completed");
        test_count++;
    endtask
    
    // Test 8: FWE pulse behavior - should be high only briefly
    task test_fifo_write_pulse;
        reset_dut();
        start_transmission(9'b0_10101010, 2'b00, 3'b001, 0);
        
        wait_for_fwe();
        
        // FWE should be high
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not high at frame end"); end
        end
        
        // After a few clocks, FWE should go low (pulse behavior)
        repeat (2) @(negedge Clk);
        if (FWE === 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE stays high too long"); end
        end
        
        $display("PASS: [REQ_FIFO_WRITE_ENABLE] fifo_write_pulse test completed");
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Rst = 1;
        DAV = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b001;
        TD = 9'b0;
        MISO = 0;
        
        // Wait for reset
        @(negedge Clk);
        @(negedge Clk);
        Rst = 0;
        @(negedge Clk);
        @(negedge Clk);
        
        // Run tests
        test_fifo_write_ready();
        test_fifo_write_not_ready();
        test_fifo_write_lsb();
        test_fifo_write_modes();
        test_fifo_write_rates();
        test_fifo_write_miso();
        test_fifo_write_no_dav();
        test_fifo_write_pulse();
        
        // All tests passed
        $display("PASS: [REQ_FIFO_WRITE_ENABLE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module spixif_combined_tb;
    tb_REQ_RESET_INIT u_REQ_RESET_INIT();
    tb_REQ_CONFIG_CAPTURE u_REQ_CONFIG_CAPTURE();
    tb_REQ_LOAD_AND_START u_REQ_LOAD_AND_START();
    tb_REQ_CLOCK_DIVIDER u_REQ_CLOCK_DIVIDER();
    tb_REQ_SCK_GENERATION u_REQ_SCK_GENERATION();
    tb_REQ_DATA_SHIFT_OUT u_REQ_DATA_SHIFT_OUT();
    tb_REQ_DATA_SHIFT_IN u_REQ_DATA_SHIFT_IN();
    tb_REQ_BIT_COUNTING u_REQ_BIT_COUNTING();
    tb_REQ_FRAME_COMPLETION u_REQ_FRAME_COMPLETION();
    tb_REQ_FIFO_WRITE_ENABLE u_REQ_FIFO_WRITE_ENABLE();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_CONFIG_CAPTURE.__req_done && u_REQ_LOAD_AND_START.__req_done && u_REQ_CLOCK_DIVIDER.__req_done && u_REQ_SCK_GENERATION.__req_done && u_REQ_DATA_SHIFT_OUT.__req_done && u_REQ_DATA_SHIFT_IN.__req_done && u_REQ_BIT_COUNTING.__req_done && u_REQ_FRAME_COMPLETION.__req_done && u_REQ_FIFO_WRITE_ENABLE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
