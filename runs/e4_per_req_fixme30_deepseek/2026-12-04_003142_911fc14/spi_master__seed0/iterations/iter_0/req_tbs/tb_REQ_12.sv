`timescale 1ns/1ps

module tb_REQ_12;
    // DUT interface signals
    logic clk;
    logic rst;
    logic [7:0] data;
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
    task initialize_dut();
        rst = 1;
        data = 8'h00;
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
    task wait_for_idle();
        // Wait for buffempty to be high and ss to be high
        wait(buffempty === 1'b1 && ss === 1'b1);
        #1;
    endtask
    
    // Task to perform a write operation
    task write_data(input [7:0] write_val);
        data = write_val;
        wr = 1;
        @(posedge clk);
        #1;
        wr = 0;
        data = 8'hzz;
    endtask
    
    // Task to wait for transmission completion
    task wait_for_transmission();
        // Wait for charreceived pulse
        wait(charreceived === 1'b1);
        @(posedge clk);
        #1;
        // Wait for idle state
        wait_for_idle();
    endtask
    
    // Test 1: Check MOSI is high when SS is high (idle state)
    task test_ss_high();
        $display("  Test: SS high - MOSI should be high");
        
        // Initialize and wait for idle
        initialize_dut();
        wait_for_idle();
        
        // Check MOSI is high when SS is high
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] SS should be high in idle state");
        end
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high when SS is high (idle state), got %b", mosi);
        end
        
        test_count++;
        $display("  PASS: SS high - MOSI is high");
    endtask
    
    // Test 2: Check MOSI reflects internal signal when SS is low
    task test_ss_low();
        logic [7:0] test_data;
        logic expected_mosi;
        
        $display("  Test: SS low - MOSI reflects internal signal");
        
        // Test with MSB first, mode 0
        test_data = 8'b10110010;
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b000;
        
        // Initialize and write data
        initialize_dut();
        write_data(test_data);
        
        // Wait for transmission to start (SS should go low)
        wait(ss === 1'b0);
        #1;
        
        // Check that MOSI is not high when SS is low (should reflect internal signal)
        // During transmission, MOSI should be driven by shift register
        // We'll check that MOSI is not stuck high
        if (mosi === 1'b1) begin
            // MOSI could be high if first bit is 1, so check over multiple cycles
            // Wait a few clock cycles and check if MOSI changes
            repeat (4) @(posedge clk);
            #1;
            if (mosi === 1'b1) begin
                $fatal(1, "FAIL: [REQ_12] MOSI appears stuck high during transmission");
            end
        end
        
        // Wait for transmission to complete
        wait_for_transmission();
        
        // After transmission, SS should be high and MOSI should be high
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] SS should return high after transmission");
        end
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high after transmission completes (SS high)");
        end
        
        test_count++;
        $display("  PASS: SS low - MOSI reflects internal signal");
    endtask
    
    // Test 3: Verify MOSI behavior during transmission with different data patterns
    task test_mosi_during_transmission();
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
        
        initialize_dut();
        write_data(test_data);
        
        // Wait for transmission to start
        wait(ss === 1'b0);
        #1;
        
        // Sample MOSI during transmission
        // For MSB first, first bit should be bit 7
        expected_data = test_data;
        
        // Sample at each SCK edge (we'll sample at posedge of sck)
        for (bit_index = 7; bit_index >= 0; bit_index--) begin
            // Wait for sck edge
            @(posedge sck);
            #1;
            expected_bit = expected_data[bit_index];
            if (mosi !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_12] MOSI mismatch at bit %0d: expected %b, got %b", 
                       bit_index, expected_bit, mosi);
            end
        end
        
        // Wait for transmission to complete
        wait_for_transmission();
        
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
                $fatal(1, "FAIL: [REQ_12] MOSI mismatch at bit %0d (LSB first): expected %b, got %b", 
                       bit_index, expected_bit, mosi);
            end
        end
        
        // Wait for transmission to complete
        wait_for_transmission();
        
        test_count++;
        $display("  PASS: MOSI data pattern during transmission");
    endtask
    
    // Test 4: Verify MOSI high when SS high after reset
    task test_mosi_after_reset();
        $display("  Test: MOSI high after reset");
        
        initialize_dut();
        #1;
        
        // After reset, SS should be high and MOSI should be high
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] SS should be high after reset");
        end
        if (mosi !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_12] MOSI should be high after reset when SS is high");
        end
        
        test_count++;
        $display("  PASS: MOSI high after reset");
    endtask
    
    // Test 5: Verify MOSI behavior with different SPI modes
    task test_mosi_different_modes();
        logic [7:0] test_data;
        integer mode_idx;
        
        $display("  Test: MOSI behavior across SPI modes");
        
        for (mode_idx = 0; mode_idx < 4; mode_idx++) begin
            test_data = 8'hA5;
            lsbfirst = 0;
            mode = mode_idx[1:0];
            prescaller = 3'b000;
            
            initialize_dut();
            write_data(test_data);
            
            // Wait for transmission to start
            wait(ss === 1'b0);
            #1;
            
            // Check MOSI is not high when SS is low (should be driven by data)
            // Sample a few bits to verify data is being transmitted
            repeat (2) begin
                @(posedge sck);
                #1;
                // MOSI should be either 0 or 1, not high impedance
                if (mosi !== 0 && mosi !== 1) begin
                    $fatal(1, "FAIL: [REQ_12] MOSI should be driven during transmission (mode %0d)", mode_idx);
                end
            end
            
            // Wait for transmission to complete
            wait_for_transmission();
            
            // After transmission, MOSI should be high
            if (mosi !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_12] MOSI should be high after transmission (mode %0d)", mode_idx);
            end
        end
        
        test_count++;
        $display("  PASS: MOSI behavior across SPI modes");
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_12 tests: MOSI output behavior");
        
        // Run all tests
        test_mosi_after_reset();
        test_ss_high();
        test_ss_low();
        test_mosi_during_transmission();
        test_mosi_different_modes();
        
        // All tests passed
        $display("PASS: [REQ_12]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_12] Testbench timeout");
    end

endmodule
