`timescale 1ns/1ps

// ===== Requirement Group: REQ_01 =====
module tb_REQ_01;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic wr;
    logic rd;
    logic buffempty;
    logic [2:0] prescaller;
    logic sck;
    logic mosi;
    logic miso;
    logic ss;
    logic lsbfirst;
    logic [1:0] mode;
    logic senderr;
    logic res_senderr;
    logic charreceived;
    
    // Testbench control
    logic [7:0] data_drive;
    logic data_enable;
    assign data = data_enable ? data_drive : 8'bz;
    
    // DUT instantiation
    spi_master dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Task to check reset state
    task check_reset_state(input string scenario);
        begin
            // Check buffer empty flag
            if (buffempty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] %s: buffempty not high after reset", scenario); end
            end
            
            // Check SPI control signals
            if (ss !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] %s: ss not high after reset", scenario); end
            end
            
            if (senderr !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] %s: senderr not low after reset", scenario); end
            end
            
            if (charreceived !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] %s: charreceived not low after reset", scenario); end
            end
            
            // Check data bus is high impedance only when not driving it
            if (!data_enable && data !== 8'bz) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] %s: data bus not high impedance after reset", scenario); end
            end
            
            // Check SPI clock is in idle state
            if (sck !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] %s: sck not low after reset", scenario); end
            end
            
            // Check MOSI is high (idle state)
            if (mosi !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] %s: mosi not high after reset", scenario); end
            end
        end
    endtask
    
    // Test scenario: reset_active
    task test_reset_active;
        begin
            // Apply reset
            rst = 1'b1;
            @(negedge clk);
            
            // Check all outputs after reset
            check_reset_state("reset_active");
            
            // Verify reset remains active with different input combinations
            data_enable = 1'b1;
            data_drive = 8'hA5;
            wr = 1'b1;
            rd = 1'b1;
            prescaller = 3'b101;
            lsbfirst = 1'b1;
            mode = 2'b11;
            res_senderr = 1'b1;
            miso = 1'b0;
            
            @(negedge clk);
            
            // Check outputs still in reset state (skip data bus check since we're driving it)
            check_reset_state("reset_active_with_inputs");
            
            // Cleanup
            data_enable = 1'b0;
            data_drive = 8'bz;
            wr = 1'b0;
            rd = 1'b0;
            res_senderr = 1'b0;
        end
    endtask
    
    // Test scenario: reset_released
    task test_reset_released;
        begin
            // Apply reset
            rst = 1'b1;
            @(negedge clk);
            
            // Release reset
            rst = 1'b0;
            @(negedge clk);
            
            // Check outputs remain in reset state after release
            check_reset_state("reset_released");
            
            // Verify no spurious activity after reset release
            @(negedge clk);
            check_reset_state("reset_released_settled");
            
            // Test that buffer remains empty and no transmission starts
            if (ss !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] reset_released: ss went low without write operation"); end
            end
            
            if (sck !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] reset_released: sck toggling without write operation"); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
        rst = 1'b0;
        data_enable = 1'b0;
        data_drive = 8'bz;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        res_senderr = 1'b0;
        miso = 1'b1;
        
        // Wait for initial clock edges
        @(negedge clk);
        @(negedge clk);
        
        // Run test scenarios
        test_reset_active();
        test_reset_released();
        
        // Additional corner case: reset during operation
        begin
            // Start a write operation
            rst = 1'b0;
            @(negedge clk);
            data_enable = 1'b1;
            data_drive = 8'h55;
            wr = 1'b1;
            @(negedge clk);
            wr = 1'b0;
            data_enable = 1'b0;
            data_drive = 8'bz;
            
            // Wait for transmission to start
            repeat (4) @(negedge clk);
            
            // Apply reset during operation
            rst = 1'b1;
            @(negedge clk);
            
            // Check reset state
            check_reset_state("reset_during_operation");
            
            // Release reset
            rst = 1'b0;
            @(negedge clk);
            
            // Verify clean state after reset during operation
            check_reset_state("reset_during_operation_released");
            
            // Verify no transmission continues
            if (ss !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] reset_during_operation: ss not high after reset release"); end
            end
        end
        
        // Test reset with different mode and prescaler values
        begin
            rst = 1'b1;
            @(negedge clk);
            
            // Set different configurations
            prescaller = 3'b111;
            lsbfirst = 1'b1;
            mode = 2'b10;
            
            @(negedge clk);
            check_reset_state("reset_different_config");
            
            rst = 1'b0;
            @(negedge clk);
            check_reset_state("reset_different_config_released");
        end
        
        // All tests passed
        $display("PASS: [REQ_01]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_01] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_12 =====
module tb_REQ_12;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic wr;
    logic rd;
    logic buffempty;
    logic [2:0] prescaller;
    logic sck;
    logic mosi;
    logic miso;
    logic ss;
    logic lsbfirst;
    logic [1:0] mode;
    logic senderr;
    logic res_senderr;
    logic charreceived;
    
    // Data drive signal for inout port
    logic [7:0] data_drive;
    assign data = data_drive;
    
    // Testbench control
    integer test_count = 0;
    
    // DUT instantiation
    spi_master dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to initialize DUT
    task initialize_dut;
        rst = 1;
        data_drive = 8'h00;
        wr = 0;
        rd = 0;
        prescaller = 3'b000;
        miso = 0;
        lsbfirst = 0;
        mode = 2'b00;
        res_senderr = 0;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task to wait for idle state
    task wait_for_idle;
        // Wait for buffempty to be high and ss to be high
        wait(buffempty === 1'b1 && ss === 1'b1);
        #1;
    endtask
    
    // Task to perform a write operation
    task write_data(input [7:0] write_val);
        data_drive = write_val;
        wr = 1;
        @(posedge clk);
        #1;
        wr = 0;
        data_drive = 8'hzz;
    endtask
    
    // Task to wait for transmission completion
    task wait_for_transmission;
        // Wait for charreceived pulse
        wait(charreceived === 1'b1);
        @(posedge clk);
        #1;
        // Wait for idle state
        wait_for_idle;
    endtask
    
    // Test 1: Check MOSI is high when SS is high (idle state)
    task test_ss_high;
        $display("  Test: SS high - MOSI should be high");
        
        // Initialize and wait for idle
        initialize_dut;
        wait_for_idle;
        
        // Check MOSI is high when SS is high
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] SS should be high in idle state"); end
        end
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be high when SS is high (idle state), got %b", mosi); end
        end
        
        test_count++;
        $display("  PASS: SS high - MOSI is high");
    endtask
    
    // Test 2: Check MOSI reflects internal signal when SS is low
    task test_ss_low;
        logic [7:0] test_data;
        
        $display("  Test: SS low - MOSI reflects internal signal");
        
        // Test with MSB first, mode 0
        test_data = 8'b10110010;
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b000;
        
        // Initialize and write data
        initialize_dut;
        write_data(test_data);
        
        // Wait for transmission to start (SS should go low)
        wait(ss === 1'b0);
        #1;
        
        // Check that MOSI is driven (not high impedance) when SS is low
        if (mosi !== 0 && mosi !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be driven (0 or 1) when SS is low, got %b", mosi); end
        end
        
        // Wait for transmission to complete
        wait_for_transmission;
        
        // After transmission, SS should be high and MOSI should be high
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] SS should return high after transmission"); end
        end
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be high after transmission completes (SS high)"); end
        end
        
        test_count++;
        $display("  PASS: SS low - MOSI reflects internal signal");
    endtask
    
    // Test 3: Verify MOSI behavior during transmission with different data patterns
    task test_mosi_during_transmission;
        logic [7:0] test_data;
        logic [7:0] expected_data;
        integer bit_index;
        logic expected_bit;
        
        $display("  Test: MOSI data pattern during transmission");
        
        // Test with MSB first
        test_data = 8'b10110010;
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b000;
        
        initialize_dut;
        write_data(test_data);
        
        // Wait for transmission to start
        wait(ss === 1'b0);
        #1;
        
        // Sample MOSI during transmission
        // For MSB first, first bit should be bit 7
        expected_data = test_data;
        
        // Sample at each SCK edge (sample after edge to avoid race)
        for (bit_index = 7; bit_index >= 0; bit_index--) begin
            // Wait for sck edge
            @(posedge sck);
            #1;
            expected_bit = expected_data[bit_index];
            if (mosi !== expected_bit) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI mismatch at bit %0d: expected %b, got %b", 
                       bit_index, expected_bit, mosi); end
            end
        end
        
        // Wait for transmission to complete
        wait_for_transmission;
        
        // Test with LSB first
        test_data = 8'b11001010;
        lsbfirst = 1;
        mode = 2'b00;
        prescaller = 3'b000;
        
        write_data(test_data);
        
        // Wait for transmission to start
        wait(ss === 1'b0);
        #1;
        
        // For LSB first, first bit should be bit 0
        expected_data = test_data;
        
        // Sample at each SCK edge
        for (bit_index = 0; bit_index < 8; bit_index++) begin
            @(posedge sck);
            #1;
            expected_bit = expected_data[bit_index];
            if (mosi !== expected_bit) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI mismatch at bit %0d (LSB first): expected %b, got %b", 
                       bit_index, expected_bit, mosi); end
            end
        end
        
        // Wait for transmission to complete
        wait_for_transmission;
        
        test_count++;
        $display("  PASS: MOSI data pattern during transmission");
    endtask
    
    // Test 4: Verify MOSI high when SS high after reset
    task test_mosi_after_reset;
        $display("  Test: MOSI high after reset");
        
        initialize_dut;
        #1;
        
        // After reset, SS should be high and MOSI should be high
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] SS should be high after reset"); end
        end
        if (mosi !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be high after reset when SS is high"); end
        end
        
        test_count++;
        $display("  PASS: MOSI high after reset");
    endtask
    
    // Test 5: Verify MOSI behavior with different SPI modes
    task test_mosi_different_modes;
        logic [7:0] test_data;
        integer mode_idx;
        
        $display("  Test: MOSI behavior across SPI modes");
        
        for (mode_idx = 0; mode_idx < 4; mode_idx++) begin
            test_data = 8'hA5;
            lsbfirst = 0;
            mode = mode_idx[1:0];
            prescaller = 3'b000;
            
            initialize_dut;
            write_data(test_data);
            
            // Wait for transmission to start
            wait(ss === 1'b0);
            #1;
            
            // Check MOSI is driven (not high impedance) when SS is low
            if (mosi !== 0 && mosi !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be driven during transmission (mode %0d)", mode_idx); end
            end
            
            // Sample a few bits to verify data is being transmitted
            repeat (2) begin
                @(posedge sck);
                #1;
                // MOSI should be either 0 or 1, not high impedance
                if (mosi !== 0 && mosi !== 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be driven during transmission (mode %0d)", mode_idx); end
                end
            end
            
            // Wait for transmission to complete
            wait_for_transmission;
            
            // After transmission, MOSI should be high
            if (mosi !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be high after transmission (mode %0d)", mode_idx); end
            end
        end
        
        test_count++;
        $display("  PASS: MOSI behavior across SPI modes");
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_12 tests: MOSI output behavior");
        
        // Run all tests
        test_mosi_after_reset;
        test_ss_high;
        test_ss_low;
        test_mosi_during_transmission;
        test_mosi_different_modes;
        
        // All tests passed
        $display("PASS: [REQ_12]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] Testbench timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module spi_master_combined_tb;
    tb_REQ_01 u_REQ_01();
    tb_REQ_12 u_REQ_12();

    initial begin
        wait (u_REQ_01.__req_done && u_REQ_12.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
