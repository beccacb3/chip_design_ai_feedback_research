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

// ===== Combined Top-Level Runner =====
module spi_master_combined_tb;
    tb_REQ_07 u_REQ_07();
    tb_REQ_11 u_REQ_11();

    initial begin
        wait (u_REQ_07.__req_done && u_REQ_11.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
