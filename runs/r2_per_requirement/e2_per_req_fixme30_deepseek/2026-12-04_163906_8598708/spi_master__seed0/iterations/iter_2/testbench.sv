`timescale 1ns/1ps

// ===== Requirement Group: REQ_07 =====
module tb_REQ_07;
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
    integer test_count = 0;
    logic [7:0] tx_data_reg;
    logic [7:0] rx_data_reg;
    
    // Tri-state data bus control
    logic [7:0] data_drive;
    logic data_drive_en;
    
    assign data = data_drive_en ? data_drive : 8'hZZ;
    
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
    
    // Task to reset DUT
    task reset_dut;
        rst = 1;
        wr = 0;
        rd = 0;
        res_senderr = 0;
        miso = 0;
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b000;
        data_drive = 8'h00;
        data_drive_en = 0;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
    endtask
    
    // Task to wait for busy state
    task wait_for_busy;
        // Wait for ss to go low indicating busy state
        wait(ss == 0);
    endtask
    
    // Task to wait for idle state
    task wait_for_idle;
        // Wait for ss to go high indicating idle
        wait(ss == 1);
    endtask
    
    // Task to start a transmission
    task start_transmission(input [7:0] tx_data, input bit_order, input [1:0] spi_mode);
        // Set configuration
        lsbfirst = bit_order;
        mode = spi_mode;
        prescaller = 3'b000; // Fastest clock for testing
        
        // Write data
        @(negedge clk);
        data_drive = tx_data;
        data_drive_en = 1;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_drive_en = 0;
    endtask
    
    // Task to check MISO shifting for MSB first
    task check_msb_shift(input [7:0] tx_data, input [7:0] rx_data);
        integer bit_idx;
        logic [7:0] expected_mosi;
        logic [7:0] expected_miso;
        
        expected_mosi = tx_data;
        expected_miso = rx_data;
        
        // Wait for busy state
        wait_for_busy();
        
        // Check each bit transmission
        for (bit_idx = 7; bit_idx >= 0; bit_idx--) begin
            // Wait for appropriate clock edge based on mode
            if (mode[1] == 0) begin
                // CPOL=0: sample on rising edge
                @(posedge sck);
            end else begin
                // CPOL=1: sample on falling edge
                @(negedge sck);
            end
            
            // Check MOSI output
            if (mosi !== expected_mosi[bit_idx]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] MSB shift MOSI mismatch at bit %0d: expected %b, got %b", 
                       bit_idx, expected_mosi[bit_idx], mosi); end
            end
            
            // Set MISO input
            miso = expected_miso[bit_idx];
            
            // Wait for next clock edge to complete shift
            if (mode[1] == 0) begin
                @(negedge sck);
            end else begin
                @(posedge sck);
            end
        end
        
        // Wait for transmission complete
        wait_for_idle();
        
        // Check received data
        @(negedge clk);
        rd = 1;
        @(negedge clk);
        rd = 0;
        
        if (data !== expected_miso) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] MSB shift received data mismatch: expected %h, got %h", 
                   expected_miso, data); end
        end
    endtask
    
    // Task to check MISO shifting for LSB first
    task check_lsb_shift(input [7:0] tx_data, input [7:0] rx_data);
        integer bit_idx;
        logic [7:0] expected_mosi;
        logic [7:0] expected_miso;
        
        expected_mosi = tx_data;
        expected_miso = rx_data;
        
        // Wait for busy state
        wait_for_busy();
        
        // Check each bit transmission
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            // Wait for appropriate clock edge based on mode
            if (mode[1] == 0) begin
                // CPOL=0: sample on rising edge
                @(posedge sck);
            end else begin
                // CPOL=1: sample on falling edge
                @(negedge sck);
            end
            
            // Check MOSI output
            if (mosi !== expected_mosi[bit_idx]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] LSB shift MOSI mismatch at bit %0d: expected %b, got %b", 
                       bit_idx, expected_mosi[bit_idx], mosi); end
            end
            
            // Set MISO input
            miso = expected_miso[bit_idx];
            
            // Wait for next clock edge to complete shift
            if (mode[1] == 0) begin
                @(negedge sck);
            end else begin
                @(posedge sck);
            end
        end
        
        // Wait for transmission complete
        wait_for_idle();
        
        // Check received data
        @(negedge clk);
        rd = 1;
        @(negedge clk);
        rd = 0;
        
        if (data !== expected_miso) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] LSB shift received data mismatch: expected %h, got %h", 
                   expected_miso, data); end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 0;
        wr = 0;
        rd = 0;
        res_senderr = 0;
        miso = 0;
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b000;
        data_drive = 8'h00;
        data_drive_en = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: MSB first, MISO = 0
        $display("Test: msb_shift_miso_0");
        start_transmission(8'hA5, 0, 2'b00);
        check_msb_shift(8'hA5, 8'h00);
        test_count++;
        
        // Test 2: MSB first, MISO = 1
        $display("Test: msb_shift_miso_1");
        reset_dut();
        start_transmission(8'h5A, 0, 2'b00);
        check_msb_shift(8'h5A, 8'hFF);
        test_count++;
        
        // Test 3: LSB first, MISO = 0
        $display("Test: lsb_shift_miso_0");
        reset_dut();
        start_transmission(8'hA5, 1, 2'b00);
        check_lsb_shift(8'hA5, 8'h00);
        test_count++;
        
        // Test 4: LSB first, MISO = 1
        $display("Test: lsb_shift_miso_1");
        reset_dut();
        start_transmission(8'h5A, 1, 2'b00);
        check_lsb_shift(8'h5A, 8'hFF);
        test_count++;
        
        // Test with different SPI modes to ensure phase handling
        // Test 5: MSB first, mode 1 (CPOL=0, CPHA=1)
        $display("Test: msb_shift_miso_0_mode1");
        reset_dut();
        start_transmission(8'hA5, 0, 2'b01);
        check_msb_shift(8'hA5, 8'h00);
        test_count++;
        
        // Test 6: LSB first, mode 2 (CPOL=1, CPHA=0)
        $display("Test: lsb_shift_miso_1_mode2");
        reset_dut();
        start_transmission(8'h5A, 1, 2'b10);
        check_lsb_shift(8'h5A, 8'hFF);
        test_count++;
        
        // Test 7: MSB first, mode 3 (CPOL=1, CPHA=1)
        $display("Test: msb_shift_miso_1_mode3");
        reset_dut();
        start_transmission(8'hA5, 0, 2'b11);
        check_msb_shift(8'hA5, 8'hFF);
        test_count++;
        
        // Test 8: LSB first, mode 3 (CPOL=1, CPHA=1)
        $display("Test: lsb_shift_miso_0_mode3");
        reset_dut();
        start_transmission(8'h5A, 1, 2'b11);
        check_lsb_shift(8'h5A, 8'h00);
        test_count++;
        
        $display("PASS: [REQ_07]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_10 =====
module tb_REQ_10;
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
    int test_count;
    
    // Data drive signals for tri-state control
    logic [7:0] data_drive;
    logic data_drive_en;
    
    // Tri-state data bus
    assign data = data_drive_en ? data_drive : 8'hZ;
    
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
    
    // Task to reset DUT
    task reset_dut();
        rst = 1;
        wr = 0;
        rd = 0;
        data_drive = 8'h00;
        data_drive_en = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] write_val);
        @(negedge clk);
        data_drive = write_val;
        data_drive_en = 1;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_drive_en = 0;
        data_drive = 8'h00;
    endtask
    
    // Task to wait for transmission completion
    task wait_for_transmission();
        int wait_count;
        wait_count = 0;
        while (buffempty == 0 && wait_count < 1000) begin
            @(negedge clk);
            wait_count++;
        end
        if (wait_count >= 1000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_10] Transmission timeout"); end
        end
    endtask
    
    // Task to check data port is driven (not high-impedance) when rd is asserted
    task check_read_active();
        logic [7:0] read_val;
        
        // Reset DUT
        reset_dut();
        
        // Write data to DUT
        write_data(8'hA5);
        
        // Wait for transmission to complete
        wait_for_transmission();
        
        // Assert rd and sample data
        @(negedge clk);
        rd = 1;
        @(negedge clk);
        read_val = data;
        rd = 0;
        
        // Check that data port is driven (not high-impedance)
        if (read_val === 8'hXX) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_10] Read active: data port is high-impedance when rd is asserted"); end
        end
        
        // Check that data port is not all Z's
        if (read_val === 8'hZZ) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_10] Read active: data port is high-impedance when rd is asserted"); end
        end
        
        $display("PASS: [REQ_10] read_active test passed");
    endtask
    
    // Task to check data port is high-impedance when rd is not asserted
    task check_read_inactive();
        logic [7:0] read_val;
        
        // Reset DUT
        reset_dut();
        
        // Write data to DUT
        write_data(8'h5A);
        
        // Wait for transmission to complete
        wait_for_transmission();
        
        // Ensure rd is deasserted
        @(negedge clk);
        rd = 0;
        @(negedge clk);
        
        // Sample data port
        read_val = data;
        
        // Check that data port is high-impedance (all Z's)
        if (read_val !== 8'hZZ) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_10] Read inactive: data port is not high-impedance when rd is not asserted. Got %h", read_val); end
        end
        
        $display("PASS: [REQ_10] read_inactive test passed");
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Run tests
        check_read_active();
        test_count++;
        
        check_read_inactive();
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_10]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_10] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_11 =====
module tb_REQ_11;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;  // inout port must be wire
    logic [7:0] data_drive;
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
    
    // Bidirectional data port handling
    assign data = (wr) ? data_drive : 8'hz;
    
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
    
    // Task to reset DUT
    task reset_dut;
        rst = 1;
        wr = 0;
        rd = 0;
        data_drive = 8'h00;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] write_val);
        @(negedge clk);
        data_drive = write_val;
        wr = 1;
        @(posedge clk);
        #1;
        wr = 0;
        data_drive = 8'h00;
    endtask
    
    // Task to wait for transmission completion
    task wait_for_idle;
        // Wait until DUT returns to idle (buffempty becomes 1 after busy)
        wait (buffempty == 1);
        #1;
    endtask
    
    // Task to check SCK polarity for CPOL=0
    task check_cpol_zero;
        logic [7:0] test_data;
        integer bit_count;
        
        $display("Testing CPOL=0 (mode=00)");
        
        // Reset DUT
        reset_dut();
        
        // Configure for CPOL=0, MSB first
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'b001; // Small prescaler for faster test
        
        // Write test data
        test_data = 8'hA5;
        write_data(test_data);
        
        // Wait for transmission to start
        wait (ss == 0);
        #1;
        
        // Check SCK during transmission
        // For CPOL=0, SCK should be 0 in idle and toggle during transmission
        for (bit_count = 0; bit_count < 16; bit_count++) begin
            @(posedge clk);
            #1;
            // SCK should be low when CPOL=0 and not actively toggling
            // During transmission, SCK toggles based on prescaler
            // We just verify it's not stuck high
            if (sck !== 0 && sck !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] SCK invalid value in CPOL=0 mode"); end
            end
        end
        
        // Wait for transmission complete
        wait_for_idle();
        
        // Verify SCK returns to 0 (CPOL=0 idle state)
        #1;
        if (sck !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] SCK not low after transmission with CPOL=0"); end
        end
        
        $display("CPOL=0 check passed");
    endtask
    
    // Task to check SCK polarity for CPOL=1
    task check_cpol_one;
        logic [7:0] test_data;
        integer bit_count;
        
        $display("Testing CPOL=1 (mode=10)");
        
        // Reset DUT
        reset_dut();
        
        // Configure for CPOL=1, MSB first
        mode = 2'b10;
        lsbfirst = 0;
        prescaller = 3'b001; // Small prescaler for faster test
        
        // Write test data
        test_data = 8'h5A;
        write_data(test_data);
        
        // Wait for transmission to start
        wait (ss == 0);
        #1;
        
        // Check SCK during transmission
        // For CPOL=1, SCK should be 1 in idle and toggle during transmission
        for (bit_count = 0; bit_count < 16; bit_count++) begin
            @(posedge clk);
            #1;
            // SCK should be high when CPOL=1 and not actively toggling
            if (sck !== 0 && sck !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] SCK invalid value in CPOL=1 mode"); end
            end
        end
        
        // Wait for transmission complete
        wait_for_idle();
        
        // Verify SCK returns to 1 (CPOL=1 idle state)
        #1;
        if (sck !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] SCK not high after transmission with CPOL=1"); end
        end
        
        $display("CPOL=1 check passed");
    endtask
    
    // Task to verify SCK toggling behavior
    task check_sck_toggle;
        logic [7:0] test_data;
        logic prev_sck;
        integer toggle_count;
        integer sample_count;
        
        $display("Testing SCK toggling with prescaler");
        
        // Test with CPOL=0
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'b001;
        
        test_data = 8'hFF;
        write_data(test_data);
        
        wait (ss == 0);
        #1;
        
        // Count SCK toggles during transmission
        toggle_count = 0;
        sample_count = 0;
        prev_sck = sck;
        
        // Sample for a fixed number of clock cycles
        while (ss == 0 && sample_count < 100) begin
            @(posedge clk);
            #1;
            if (sck !== prev_sck) begin
                toggle_count++;
                prev_sck = sck;
            end
            sample_count++;
        end
        
        // SCK should toggle at least once during transmission
        if (toggle_count == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] SCK did not toggle during transmission"); end
        end
        
        $display("SCK toggled %0d times during transmission", toggle_count);
        
        // Wait for completion
        wait_for_idle();
        
        // Test with CPOL=1
        reset_dut();
        mode = 2'b10;
        lsbfirst = 0;
        prescaller = 3'b001;
        
        test_data = 8'hFF;
        write_data(test_data);
        
        wait (ss == 0);
        #1;
        
        // Count SCK toggles during transmission
        toggle_count = 0;
        sample_count = 0;
        prev_sck = sck;
        
        // Sample for a fixed number of clock cycles
        while (ss == 0 && sample_count < 100) begin
            @(posedge clk);
            #1;
            if (sck !== prev_sck) begin
                toggle_count++;
                prev_sck = sck;
            end
            sample_count++;
        end
        
        // SCK should toggle at least once during transmission
        if (toggle_count == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] SCK did not toggle during transmission with CPOL=1"); end
        end
        
        $display("SCK toggled %0d times during transmission (CPOL=1)", toggle_count);
        
        wait_for_idle();
    endtask
    
    // Task to verify SCK frequency with different prescalers
    task check_prescaler_effect;
        logic [7:0] test_data;
        integer toggle_count1, toggle_count2;
        integer sample_count;
        logic prev_sck;
        
        $display("Testing prescaler effect on SCK");
        
        // Test with prescaler=1
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'b001;
        
        test_data = 8'hAA;
        write_data(test_data);
        
        wait (ss == 0);
        #1;
        
        toggle_count1 = 0;
        sample_count = 0;
        prev_sck = sck;
        
        while (ss == 0 && sample_count < 50) begin
            @(posedge clk);
            #1;
            if (sck !== prev_sck) begin
                toggle_count1++;
                prev_sck = sck;
            end
            sample_count++;
        end
        
        wait_for_idle();
        
        // Test with prescaler=2
        reset_dut();
        mode = 2'b00;
        lsbfirst = 0;
        prescaller = 3'b010;
        
        test_data = 8'hAA;
        write_data(test_data);
        
        wait (ss == 0);
        #1;
        
        toggle_count2 = 0;
        sample_count = 0;
        prev_sck = sck;
        
        while (ss == 0 && sample_count < 50) begin
            @(posedge clk);
            #1;
            if (sck !== prev_sck) begin
                toggle_count2++;
                prev_sck = sck;
            end
            sample_count++;
        end
        
        wait_for_idle();
        
        // Larger prescaler should result in fewer toggles in same sample window
        if (toggle_count2 >= toggle_count1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] Larger prescaler did not reduce SCK frequency"); end
        end
        
        $display("Prescaler effect verified: toggles with pres=1: %0d, pres=2: %0d", 
                 toggle_count1, toggle_count2);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        clk = 0;
        rst = 1;
        wr = 0;
        rd = 0;
        data_drive = 8'h00;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        
        // Wait for initial clock
        #10;
        
        // Run all test scenarios
        check_cpol_zero();
        check_cpol_one();
        check_sck_toggle();
        check_prescaler_effect();
        
        // All tests passed
        $display("PASS: [REQ_11]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_11] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_12 =====
module tb_REQ_12;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic [7:0] data_drive;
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
    logic [7:0] test_data;
    
    // Bidirectional data port drive
    assign data = (wr) ? data_drive : 8'hz;
    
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
    
    // Task to reset DUT
    task reset_dut;
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            data_drive = 8'h00;
            prescaller = 3'b001;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            res_senderr = 0;
            @(posedge clk);
            #1;
            rst = 0;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Task to check MOSI when SS is high
    task check_mosi_ss_high;
        begin
            // Wait for idle state (SS high)
            wait(ss == 1);
            #1;
            if (mosi !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI should be high when SS is deasserted (SS=1), got %b", mosi); end
            end
        end
    endtask
    
    // Task to check MOSI when SS is low (during transmission)
    task check_mosi_ss_low;
        begin
            logic mosi_changed;
            // Wait for SS to go low (busy state)
            wait(ss == 0);
            #1;
            // During transmission, MOSI should reflect internal signal
            // Check that MOSI is not stuck high or low by sampling over time
            mosi_changed = 0;
            repeat(16) begin
                @(posedge clk);
                #1;
                if (mosi !== 1'b1) begin
                    mosi_changed = 1;
                end
            end
            // For data patterns used, MOSI should toggle at some point
            if (!mosi_changed) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_12] MOSI appears stuck high during transmission"); end
            end
        end
    endtask
    
    // Task to perform a write and start transmission
    task start_transmission(input [7:0] write_data);
        begin
            // Wait for buffer empty
            wait(buffempty == 1);
            @(negedge clk);
            #1;
            data_drive = write_data;
            wr = 1;
            @(posedge clk);
            #1;
            wr = 0;
            data_drive = 8'h00;
            // Wait for transmission to start (SS goes low)
            wait(ss == 0);
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Test 1: Check MOSI high when SS is high (idle state)
        reset_dut();
        check_mosi_ss_high();
        
        // Test 2: Start transmission and check MOSI behavior when SS is low
        test_data = 8'hA5; // Alternating bits to ensure MOSI toggles
        start_transmission(test_data);
        check_mosi_ss_low();
        
        // Wait for transmission to complete
        wait(ss == 1);
        #1;
        
        // Test 3: Check MOSI returns high after transmission completes
        check_mosi_ss_high();
        
        // Test 4: Test with different data pattern (all zeros)
        reset_dut();
        check_mosi_ss_high();
        test_data = 8'h00;
        start_transmission(test_data);
        check_mosi_ss_low();
        wait(ss == 1);
        #1;
        check_mosi_ss_high();
        
        // Test 5: Test with all ones
        reset_dut();
        check_mosi_ss_high();
        test_data = 8'hFF;
        start_transmission(test_data);
        check_mosi_ss_low();
        wait(ss == 1);
        #1;
        check_mosi_ss_high();
        
        // Test 6: Test with LSB first mode
        reset_dut();
        lsbfirst = 1;
        check_mosi_ss_high();
        test_data = 8'hA5;
        start_transmission(test_data);
        check_mosi_ss_low();
        wait(ss == 1);
        #1;
        check_mosi_ss_high();
        
        // Test 7: Test with different SPI modes
        for (int m = 0; m < 4; m++) begin
            reset_dut();
            mode = m[1:0];
            check_mosi_ss_high();
            test_data = 8'h55;
            start_transmission(test_data);
            check_mosi_ss_low();
            wait(ss == 1);
            #1;
            check_mosi_ss_high();
        end
        
        // Test 8: Test with different prescaler values
        for (int p = 0; p < 8; p++) begin
            reset_dut();
            prescaller = p[2:0];
            check_mosi_ss_high();
            test_data = 8'h3C;
            start_transmission(test_data);
            check_mosi_ss_low();
            wait(ss == 1);
            #1;
            check_mosi_ss_high();
        end
        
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
    tb_REQ_07 u_REQ_07();
    tb_REQ_10 u_REQ_10();
    tb_REQ_11 u_REQ_11();
    tb_REQ_12 u_REQ_12();

    initial begin
        wait (u_REQ_07.__req_done && u_REQ_10.__req_done && u_REQ_11.__req_done && u_REQ_12.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
