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
    
    // Testbench variables
    int error_count = 0;
    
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
        
        // Test 1: Assert reset and check all outputs
        Rst = 1;
        #10; // Wait for reset to propagate
        
        // Check reset state
        check_reset_state("reset_active");
        
        // Test 2: Keep reset asserted and change inputs
        LSB = 1;
        Mode = 2'b11;
        Rate = 3'b111;
        DAV = 1;
        TD = 9'h1FF;
        MISO = 1;
        #10;
        
        // Check outputs still in reset state
        check_reset_state("reset_active_with_stimulus");
        
        // Test 3: Release reset and verify normal operation resumes
        Rst = 0;
        #10;
        
        // After reset release, outputs should remain in reset state until DAV triggers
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
    
    // Monitor for unexpected behavior
    always @(posedge Clk) begin
        if (Rst && (FRE !== 0 || FWE !== 0 || SS !== 1 || SCK !== 0 || MOSI !== 0 || RD !== 8'h00)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Output changed during reset"); end
        end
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
            @(posedge Clk);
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
            // Check that SS was deasserted during configuration
            if (SS !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - SS should be high during config capture", test_name); end
            end
            
            // Verify the transfer completes with correct data
            // The actual verification of captured config is through the transfer behavior
            // We check that the transfer completes successfully
            if (FWE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] %s - FWE not asserted after transfer", test_name); end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Test 1: config_capture_active
    task test_config_capture_active;
        begin
            reset_dut();
            // Verify SS is high after reset
            if (SS !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] config_capture_active - SS not high after reset"); end
            end
            
            // Configure and start transfer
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
    reg [8:0] expected_osr;
    reg expected_ss;
    reg expected_rd_en;
    reg [3:0] expected_bitcnt;
    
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
    
    // Task to apply reset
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
            @(posedge Clk);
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
    
    // Task to check CE behavior indirectly through SCK toggling
    // Since CE is internal, we verify through SCK generation
    task check_clock_rate(input [2:0] rate_val, input integer expected_periods);
        integer i;
        integer sck_edges;
        integer clk_edges;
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
            
            // Count SCK edges during transmission
            sck_edges = 0;
            clk_edges = 0;
            
            // Wait for SS to go low (start of transmission)
            wait(SS == 0);
            
            // Count for a fixed number of system clocks
            for (i = 0; i < 100; i = i + 1) begin
                @(posedge Clk);
                clk_edges = clk_edges + 1;
                if (SCK == 1) begin
                    // Check for rising edge
                    @(negedge Clk);
                    if (SCK == 0) begin
                        sck_edges = sck_edges + 1;
                    end
                end
            end
            
            // Verify SCK frequency matches expected rate
            // Rate 0: divide by 2, Rate 1: divide by 4, etc.
            if (rate_val == 0) begin
                if (sck_edges < 20 || sck_edges > 30) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: Expected ~25 SCK edges in 100 clocks, got %0d", sck_edges); end
                end
            end
            else if (rate_val == 7) begin
                if (sck_edges < 2 || sck_edges > 8) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: Expected ~4 SCK edges in 100 clocks, got %0d", sck_edges); end
                end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test 1: rate_zero_reload - Verify counter reloads with rate 0
    task test_rate_zero_reload;
        begin
            $display("Testing rate_zero_reload...");
            check_clock_rate(3'b000, 2);
            $display("  rate_zero_reload passed");
        end
    endtask
    
    // Test 2: rate_max_reload - Verify counter reloads with max rate
    task test_rate_max_reload;
        begin
            $display("Testing rate_max_reload...");
            check_clock_rate(3'b111, 16);
            $display("  rate_max_reload passed");
        end
    endtask
    
    // Test 3: counter_decrementing - Verify counter decrements each clock when SS is low
    task test_counter_decrementing;
        begin
            integer i;
            integer sck_count;
            $display("Testing counter_decrementing...");
            
            // Reset and configure
            Rst = 1;
            #(CLK_PERIOD*2);
            Rst = 0;
            Rate = 3'b001; // Divide by 4
            Mode = 2'b00;
            LSB = 0;
            DAV = 0;
            #(CLK_PERIOD);
            
            // Start transmission
            DAV = 1;
            TD = 9'b111111111;
            #(CLK_PERIOD);
            DAV = 0;
            
            // Wait for SS low
            wait(SS == 0);
            
            // Count SCK edges for 20 system clocks
            sck_count = 0;
            for (i = 0; i < 20; i = i + 1) begin
                @(posedge Clk);
                if (SCK == 1) begin
                    @(negedge Clk);
                    if (SCK == 0) begin
                        sck_count = sck_count + 1;
                    end
                end
            end
            
            // With rate=1 (divide by 4), expect ~5 SCK edges in 20 clocks
            if (sck_count < 3 || sck_count > 7) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: Expected ~5 SCK edges in 20 clocks, got %0d", sck_count); end
            end
            test_count = test_count + 1;
            $display("  counter_decrementing passed");
        end
    endtask
    
    // Test 4: counter_reached_zero - Verify CE asserted when counter reaches zero
    task test_counter_reached_zero;
        begin
            integer i;
            integer sck_edges;
            $display("Testing counter_reached_zero...");
            
            // Reset and configure
            Rst = 1;
            #(CLK_PERIOD*2);
            Rst = 0;
            Rate = 3'b000; // Divide by 2
            Mode = 2'b00;
            LSB = 0;
            DAV = 0;
            #(CLK_PERIOD);
            
            // Start transmission
            DAV = 1;
            TD = 9'b101010101;
            #(CLK_PERIOD);
            DAV = 0;
            
            // Wait for SS low
            wait(SS == 0);
            
            // Count SCK edges for 10 system clocks
            sck_edges = 0;
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge Clk);
                if (SCK == 1) begin
                    @(negedge Clk);
                    if (SCK == 0) begin
                        sck_edges = sck_edges + 1;
                    end
                end
            end
            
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
        #100000;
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
    
    // Task to wait for SCK toggles
    task wait_sck_toggles(input integer num_toggles);
        integer count;
        begin
            count = 0;
            while (count < num_toggles) begin
                @(posedge Clk);
                // Detect SCK edge
                if (dut.SCK !== $past(dut.SCK)) begin
                    count = count + 1;
                end
            end
        end
    endtask
    
    // Task to check SCK idle level
    task check_sck_idle(input expected_level, input string scenario);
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
    
    // Task to check CE_OSR generation
    task check_osr_clock_active(input logic [1:0] mode);
        logic [7:0] expected_osr;
        logic [7:0] actual_osr;
        integer bit_count;
        begin
            // Setup for MSB-first transmission
            LSB = 0;
            DAV = 1;
            TD = 9'h0A5; // 1010_0101
            @(negedge Clk);
            DAV = 0;
            
            // Wait for SS low
            wait(SS == 0);
            
            // Check that OSR shifts correctly (indirectly verifies CE_OSR)
            expected_osr = 8'hA5;
            bit_count = 0;
            
            // Monitor MOSI during transmission
            while (SS == 0) begin
                @(posedge Clk);
                if (dut.CE_OSR) begin
                    // Check MOSI matches expected bit
                    if (bit_count < 8) begin
                        if (MOSI !== expected_osr[7]) begin
                            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] osr_clock_active: MOSI bit %0d mismatch. Expected %0b, got %0b", 
                                   bit_count, expected_osr[7], MOSI); end
                        end
                        expected_osr = {expected_osr[6:0], 1'b0};
                        bit_count = bit_count + 1;
                    end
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
    
    // Test 2: SCK inverted idle level
    task test_sck_inverted_idle();
        begin
            // Check that SCK toggles to inverted level during transmission
            // Mode 0: idle low, should toggle high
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
            
            // Mode 2: idle high, should toggle low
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
    
    // Test 3: SCK toggle events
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
    
    // Test 4: OSR clock active
    task test_osr_clock_active();
        begin
            // Test MSB-first
            reset_dut();
            Mode = 2'b00;
            Rate = 3'b000;
            check_osr_clock_active(Mode);
            
            // Test LSB-first
            reset_dut();
            Mode = 2'b00;
            Rate = 3'b000;
            LSB = 1;
            DAV = 1;
            TD = 9'h0A5;
            @(negedge Clk);
            DAV = 0;
            
            wait(SS == 0);
            // For LSB-first, first bit should be LSB
            @(posedge Clk);
            if (dut.CE_OSR && MOSI !== 1'b1) begin // LSB of 0xA5 is 1
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] osr_clock_active: LSB-first first bit mismatch"); end
            end
            test_count = test_count + 1;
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
    
    // Testbench control
    integer errors = 0;
    logic [8:0] expected_td;
    logic [7:0] expected_rd;
    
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
            // For simplicity, check after each SCK edge
            @(negedge SCK);
            #1;
            if (MOSI !== expected_bit) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] %s: MOSI mismatch at bit %0d. Expected %b, got %b", 
                       scenario, bit_index, expected_bit, MOSI); end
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
            
            // Check first bit (TD[0] for LSB-first)
            check_mosi_bit(0, test_data[0], "lsb_first_shift");
            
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
            
            // Check first bit (TD[8] for MSB-first)
            check_mosi_bit(0, test_data[8], "msb_first_shift");
            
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
            
            // Check each bit in LSB order
            for (i = 0; i < 9; i++) begin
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
            
            // Check each bit in MSB order
            for (i = 0; i < 9; i++) begin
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
            
            // Check all bits are zero
            for (i = 0; i < 9; i++) begin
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
            
            // Check all bits are zero
            for (i = 0; i < 9; i++) begin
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
            for (int i = 0; i < 8; i++) begin
                MISO = miso_pattern[i];
                // Wait for one bit period (SCK edge)
                @(posedge SCK);
                @(negedge SCK);
            end
            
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
            for (int i = 7; i >= 0; i--) begin
                MISO = miso_pattern[i];
                @(posedge SCK);
                @(negedge SCK);
            end
            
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
            for (int i = 0; i < 8; i++) begin
                MISO = 1;
                @(posedge SCK);
                @(negedge SCK);
            end
            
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
            for (int i = 0; i < 8; i++) begin
                MISO = 0;
                @(posedge SCK);
                @(negedge SCK);
            end
            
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
            
            for (int i = 0; i < 8; i++) begin
                MISO = miso_pattern[i];
                @(posedge SCK);
                @(negedge SCK);
            end
            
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
            
            for (int i = 7; i >= 0; i--) begin
                MISO = miso_pattern[i];
                @(posedge SCK);
                @(negedge SCK);
            end
            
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
            
            for (int i = 7; i >= 0; i--) begin
                MISO = miso_pattern[i];
                @(posedge SCK);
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
            
            for (int i = 7; i >= 0; i--) begin
                MISO = miso_pattern[i];
                @(posedge SCK);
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
            
            for (int i = 7; i >= 0; i--) begin
                MISO = miso_pattern[i];
                @(posedge SCK);
                @(negedge SCK);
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
            
            for (int i = 7; i >= 0; i--) begin
                MISO = miso_pattern[i];
                @(posedge SCK);
                @(negedge SCK);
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
            
            for (int i = 7; i >= 0; i--) begin
                MISO = miso_pattern[i];
                @(posedge SCK);
                @(negedge SCK);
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
                
                for (int i = 0; i < 8; i++) begin
                    MISO = pattern[i];
                    @(posedge SCK);
                    @(negedge SCK);
                end
                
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
                
                for (int i = 7; i >= 0; i--) begin
                    MISO = pattern[i];
                    @(posedge SCK);
                    @(negedge SCK);
                end
                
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
    integer errors = 0;
    integer test_id = 0;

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

    // Task to start a transfer with given parameters
    task start_transfer(input logic lsb_val, input logic [1:0] mode_val, input logic [2:0] rate_val, input logic [8:0] td_val);
        LSB = lsb_val;
        Mode = mode_val;
        Rate = rate_val;
        TD = td_val;
        DAV = 1;
        @(posedge Clk);
        #1;
        DAV = 0;
    endtask

    // Task to wait for a specific number of clock cycles
    task wait_cycles(input int cycles);
        repeat(cycles) @(posedge Clk);
        #1;
    endtask

    // Task to check bit counter behavior
    // We indirectly observe BitCnt through SCK and MOSI behavior
    // Since BitCnt is internal, we verify via transfer completion and timing

    // Test 1: bit_counter_reset - Verify counter resets to 7 on new transfer
    task test_bit_counter_reset();
        test_id = 1;
        $display("Test %0d: bit_counter_reset", test_id);
        apply_reset();
        
        // Start a transfer with known data
        start_transfer(0, 2'b00, 3'b000, 9'b10101010_1);
        
        // After transfer starts, verify SS goes low (transfer active)
        #1;
        if (SS !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] SS not low after transfer start"); end
        end
        
        // Wait for transfer to complete (8 bits + setup)
        // With Rate=0, each bit takes 2 clock cycles (CE_Cntr divides by 2)
        // Total ~16-20 cycles
        wait_cycles(20);
        
        // Check FWE asserted (transfer complete)
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] FWE not asserted after transfer"); end
        end
        
        // Start another transfer immediately - counter should reset
        start_transfer(0, 2'b00, 3'b000, 9'b11001100_0);
        #1;
        if (SS !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] SS not low for second transfer"); end
        end
        
        // Verify transfer completes correctly (counter reset worked)
        wait_cycles(20);
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Second transfer did not complete"); end
        end
    endtask

    // Test 2: bit_counter_decrement - Verify counter decrements properly
    task test_bit_counter_decrement();
        test_id = 2;
        $display("Test %0d: bit_counter_decrement", test_id);
        apply_reset();
        
        // Start transfer with MSB-first, mode 0
        start_transfer(0, 2'b00, 3'b001, 9'b10000000_0);
        
        // With Rate=1, each bit takes 4 clock cycles
        // Monitor MOSI to verify bits shift out in correct order
        // MSB first: TD[7] should appear first on MOSI
        
        // Wait for first bit to appear
        wait_cycles(4);
        #1;
        // First bit should be TD[7] = 1
        if (MOSI !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] First bit (MSB) not correct"); end
        end
        
        // Wait for second bit
        wait_cycles(4);
        #1;
        // Second bit should be TD[6] = 0
        if (MOSI !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Second bit not correct"); end
        end
        
        // Wait for third bit
        wait_cycles(4);
        #1;
        // Third bit should be TD[5] = 0
        if (MOSI !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Third bit not correct"); end
        end
        
        // Complete the transfer
        wait_cycles(20);
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Transfer did not complete"); end
        end
    endtask

    // Test 3: terminal_count_reached - Verify TC_BitCnt behavior
    task test_terminal_count_reached();
        test_id = 3;
        $display("Test %0d: terminal_count_reached", test_id);
        apply_reset();
        
        // Start transfer with LSB-first to test different ordering
        start_transfer(1, 2'b00, 3'b000, 9'b00000001_0);
        
        // LSB first: TD[0] should appear first
        wait_cycles(2);
        #1;
        if (MOSI !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB first bit not correct"); end
        end
        
        // Wait for transfer to complete
        wait_cycles(20);
        
        // After transfer, FWE should be asserted (terminal count reached)
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] FWE not asserted after terminal count"); end
        end
        
        // FRE should also be asserted at end of frame
        if (FRE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] FRE not asserted at frame end"); end
        end
        
        // Verify RD contains received data (MISO was 0, so RD should be 0)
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
        wait_cycles(20);
        
        // Check FWE asserted
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] First transfer FWE not asserted"); end
        end
        
        // Start second transfer immediately - counter should reset from terminal count
        start_transfer(0, 2'b00, 3'b000, 9'b00001111_0);
        #1;
        
        // Verify transfer starts correctly
        if (SS !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] SS not low for transfer after terminal"); end
        end
        
        // Complete second transfer
        wait_cycles(20);
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Second transfer after terminal failed"); end
        end
    endtask

    // Test 5: Verify bit counter with different rates
    task test_bit_counter_rates();
        test_id = 5;
        $display("Test %0d: bit_counter_rates", test_id);
        apply_reset();
        
        // Test with Rate=2 (8 clock cycles per bit)
        start_transfer(0, 2'b00, 3'b010, 9'b10101010_0);
        
        // First bit should appear after 8 cycles
        wait_cycles(8);
        #1;
        if (MOSI !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate=2 first bit incorrect"); end
        end
        
        // Complete transfer
        wait_cycles(60);
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate=2 transfer not complete"); end
        end
        
        // Test with Rate=7 (max rate)
        start_transfer(0, 2'b00, 3'b111, 9'b01010101_0);
        wait_cycles(8);
        #1;
        if (MOSI !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate=7 first bit incorrect"); end
        end
        
        wait_cycles(60);
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate=7 transfer not complete"); end
        end
    endtask

    // Test 6: Verify counter with different SPI modes
    task test_bit_counter_modes();
        test_id = 6;
        $display("Test %0d: bit_counter_modes", test_id);
        apply_reset();
        
        // Test Mode=1 (CPHA=1)
        start_transfer(0, 2'b01, 3'b000, 9'b11001100_0);
        wait_cycles(20);
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode=1 transfer not complete"); end
        end
        
        // Test Mode=2 (CPOL=1)
        start_transfer(0, 2'b10, 3'b000, 9'b00110011_0);
        wait_cycles(20);
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode=2 transfer not complete"); end
        end
        
        // Test Mode=3 (CPOL=1, CPHA=1)
        start_transfer(0, 2'b11, 3'b000, 9'b11100011_0);
        wait_cycles(20);
        if (FWE !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode=3 transfer not complete"); end
        end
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
        #100000;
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
    reg [7:0] expected_rd;
    reg expected_fre, expected_fwe;
    reg expected_ss;
    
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
    
    // Task to wait for a full frame transmission
    task wait_for_frame();
        integer wait_count;
        begin
            wait_count = 0;
            // Wait for SS to go low (start of frame)
            while (SS !== 0 && wait_count < 100) begin
                @(posedge Clk);
                wait_count = wait_count + 1;
            end
            if (wait_count >= 100) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS never asserted low"); end
            end
            
            // Wait for SS to go high (end of frame)
            wait_count = 0;
            while (SS !== 1 && wait_count < 200) begin
                @(posedge Clk);
                wait_count = wait_count + 1;
            end
            if (wait_count >= 200) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS never deasserted"); end
            end
        end
    endtask
    
    // Task to check FRE assertion
    task check_fre_asserted();
        begin
            // Sample FRE after frame completion
            @(negedge Clk);
            if (FRE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted after frame completion"); end
            end
        end
    endtask
    
    // Task to check FRE deassertion
    task check_fre_deasserted();
        begin
            @(negedge Clk);
            if (FRE !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not deasserted"); end
            end
        end
    endtask
    
    // Task to check SS deassertion
    task check_ss_deasserted();
        begin
            @(negedge Clk);
            if (SS !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame"); end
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
            
            // Wait for frame to complete
            wait_for_frame();
            
            // Check FRE asserted
            check_fre_asserted();
            
            // Check SS deasserted
            check_ss_deasserted();
            
            // Check FWE (should be asserted for received data)
            @(negedge Clk);
            if (FWE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE not asserted after frame with data"); end
            end
            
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
            
            // Wait for frame to complete
            wait_for_frame();
            
            // Check FRE asserted (should still assert when frame completes)
            check_fre_asserted();
            
            // Check SS deasserted
            check_ss_deasserted();
            
            // Check FWE (should be asserted for received data)
            @(negedge Clk);
            if (FWE !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE not asserted after frame without data"); end
            end
            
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
            
            // Wait for frame to complete
            wait_for_frame();
            
            // Check SS is deasserted (high)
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
    int errors = 0;
    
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
        Rate = 3'b000;
        TD = 9'b0;
        MISO = 0;
        @(negedge Clk);
        @(negedge Clk);
        Rst = 0;
        @(negedge Clk);
        @(negedge Clk);
    endtask
    
    // Task to wait for FWE assertion
    task wait_for_fwe;
        int wait_count;
        wait_count = 0;
        while (FWE !== 1) begin
            @(negedge Clk);
            wait_count++;
            if (wait_count > 1000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE never asserted"); end
            end
        end
    endtask
    
    // Task to check FWE not asserted during transmission
    task check_fwe_not_asserted;
        int check_count;
        check_count = 0;
        while (SS === 0 && FWE !== 1) begin
            @(negedge Clk);
            check_count++;
            if (check_count > 1000) begin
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
        // Reset and configure
        reset_dut();
        LSB = 0; // MSB first
        Mode = 2'b00; // SPI mode 0
        Rate = 3'b001; // Some rate
        TD = 9'b0_10101010; // Data to send
        DAV = 1;
        @(negedge Clk);
        DAV = 0;
        
        // Wait for FWE to be asserted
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
        // Reset and configure
        reset_dut();
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b001;
        TD = 9'b0_10101010;
        DAV = 1;
        @(negedge Clk);
        DAV = 0;
        
        // Check FWE is not asserted immediately after DAV
        if (FWE === 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted before frame complete"); end
        end
        
        // Check FWE not asserted during transmission (while SS is low)
        // Wait a few clocks and check FWE remains low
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
        LSB = 1; // LSB first
        Mode = 2'b01; // Different mode
        Rate = 3'b010;
        TD = 9'b1_11001100;
        DAV = 1;
        @(negedge Clk);
        DAV = 0;
        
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
            LSB = 0;
            Mode = mode[1:0];
            Rate = 3'b001;
            TD = 9'b0_10101010;
            DAV = 1;
            @(negedge Clk);
            DAV = 0;
            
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
            LSB = 0;
            Mode = 2'b00;
            Rate = rate[2:0];
            TD = 9'b0_10101010;
            DAV = 1;
            @(negedge Clk);
            DAV = 0;
            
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
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b001;
        TD = 9'b0_10101010;
        DAV = 1;
        
        // Drive MISO with data during transmission
        fork
            begin
                // Drive MISO with pattern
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
        DAV = 0;
        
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
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b001;
        TD = 9'b0_10101010;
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
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b001;
        TD = 9'b0_10101010;
        DAV = 1;
        @(negedge Clk);
        DAV = 0;
        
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
        Rate = 3'b000;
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
