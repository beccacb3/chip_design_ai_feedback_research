`timescale 1ns/1ps

// ===== Requirement Group: REQ_02 =====
module tb_REQ_02;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;
    
    // Testbench signals
    logic [7:0] data_drive;
    logic data_enable;
    
    // Bidirectional data handling
    assign data = data_enable ? data_drive : 8'hZ;
    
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
    task reset_dut();
        rst = 1;
        wr = 0;
        rd = 0;
        res_senderr = 0;
        miso = 0;
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b000;
        data_enable = 0;
        data_drive = 8'h00;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
    endtask
    
    // Task to perform write operation
    task write_data(input [7:0] write_val, input [2:0] prescale_val);
        @(negedge clk);
        data_enable = 1;
        data_drive = write_val;
        prescaller = prescale_val;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_enable = 0;
        data_drive = 8'h00;
    endtask
    
    // Test procedure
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
        data_enable = 0;
        data_drive = 8'h00;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: Write when buffer is empty
        // Verify initial state
        @(negedge clk);
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Initial buffempty should be 1 after reset"); end
        end
        
        // Perform write operation
        write_data(8'hA5, 3'b101);
        
        // Check buffer-full flag toggled (buffempty should be 0)
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write to empty buffer"); end
        end
        
        // Wait for transmission to complete and buffer to empty again
        // The DUT will process the data and return to idle
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 2: Write different data with different prescaler
        write_data(8'h3C, 3'b010);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after second write to empty buffer"); end
        end
        
        // Wait for transmission to complete
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 3: Write with LSB first mode
        lsbfirst = 1;
        write_data(8'hF0, 3'b111);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with LSB first"); end
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 4: Write with different SPI modes
        lsbfirst = 0;
        mode = 2'b11;
        write_data(8'h0F, 3'b001);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with mode 3"); end
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 5: Write with mode 2
        mode = 2'b10;
        write_data(8'h55, 3'b100);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with mode 2"); end
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 6: Write with mode 1
        mode = 2'b01;
        write_data(8'hAA, 3'b011);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with mode 1"); end
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 7: Write with mode 0 (default)
        mode = 2'b00;
        write_data(8'hFF, 3'b110);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with mode 0"); end
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 8: Write with LSB first and mode 3
        lsbfirst = 1;
        mode = 2'b11;
        write_data(8'h01, 3'b000);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with LSB first and mode 3"); end
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 9: Write with LSB first and mode 2
        mode = 2'b10;
        write_data(8'h80, 3'b001);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with LSB first and mode 2"); end
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 10: Write with LSB first and mode 1
        mode = 2'b01;
        write_data(8'h7E, 3'b010);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with LSB first and mode 1"); end
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 11: Write with LSB first and mode 0
        mode = 2'b00;
        write_data(8'h81, 3'b011);
        
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with LSB first and mode 0"); end
        end
        
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 12: Verify senderr is not set on successful write
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] senderr should be 0 after successful write"); end
        end
        
        // Test 13: Verify charreceived is set after transmission
        // Wait for a write and check charreceived
        write_data(8'h42, 3'b100);
        wait(charreceived === 1'b1);
        @(negedge clk);
        
        // Test 14: Verify data can be read back
        rd = 1;
        @(negedge clk);
        rd = 0;
        
        // Test 15: Write with all ones data
        write_data(8'hFF, 3'b101);
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with all ones"); end
        end
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 16: Write with all zeros data
        write_data(8'h00, 3'b110);
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with all zeros"); end
        end
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 17: Write with alternating pattern
        write_data(8'hAA, 3'b111);
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with alternating pattern"); end
        end
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 18: Write with reverse alternating pattern
        write_data(8'h55, 3'b000);
        @(negedge clk);
        if (buffempty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should be 0 after write with reverse alternating pattern"); end
        end
        wait(buffempty === 1'b1);
        @(negedge clk);
        
        // Test 19: Verify buffer empty after all operations
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] buffempty should be 1 after all transmissions complete"); end
        end
        
        // Test 20: Verify senderr remains 0
        if (senderr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] senderr should remain 0 for all successful writes"); end
        end
        
        $display("PASS: [REQ_02]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_02] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_03 =====
module tb_REQ_03;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;
    
    // Testbench control signals
    logic [7:0] data_drive;
    logic data_enable;
    
    // Bidirectional data handling
    assign data = data_enable ? data_drive : 8'hZ;
    
    // DUT instantiation
    spi_master #(
        .WORD_LEN(8),
        .PRESCALLER_SIZE(8)
    ) dut (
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
    task reset_dut();
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            res_senderr = 0;
            prescaller = 3'b001;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            data_enable = 0;
            data_drive = 8'h00;
            @(posedge clk);
            #1;
            rst = 0;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] value);
        begin
            @(posedge clk);
            #1;
            data_enable = 1;
            data_drive = value;
            wr = 1;
            @(posedge clk);
            #1;
            wr = 0;
            data_enable = 0;
        end
    endtask
    
    // Task to check senderr value
    task check_senderr(input expected, input string check_name);
        begin
            @(posedge clk);
            #1;
            if (senderr !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] %s - senderr = %b, expected %b", check_name, senderr, expected); end
            end
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize signals
        rst = 0;
        wr = 0;
        rd = 0;
        res_senderr = 0;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        data_enable = 0;
        data_drive = 8'h00;
        
        // Reset DUT
        reset_dut();
        
        // Check initial state - senderr should be 0 after reset
        check_senderr(0, "initial reset state");
        
        // Test 1: write_when_full
        // First write to fill buffer
        write_data(8'hA5);
        #1;
        // Wait for buffer to become full (not empty)
        wait(!buffempty);
        #1;
        
        // Attempt second write while buffer is full
        write_data(8'h5A);
        #1;
        
        // Check that senderr is asserted
        check_senderr(1, "write when full");
        
        // Test 2: clear_error
        // Assert res_senderr to clear the error
        @(posedge clk);
        #1;
        res_senderr = 1;
        @(posedge clk);
        #1;
        res_senderr = 0;
        
        // Check that senderr is cleared
        check_senderr(0, "clear error with res_senderr");
        
        // Test 3: reset_clear_error
        // Generate error again
        write_data(8'hA5);
        #1;
        wait(!buffempty);
        #1;
        write_data(8'h5A);
        #1;
        check_senderr(1, "error before reset");
        
        // Assert reset to clear error
        @(posedge clk);
        #1;
        rst = 1;
        @(posedge clk);
        #1;
        rst = 0;
        
        // Check that senderr is cleared after reset
        check_senderr(0, "clear error with reset");
        
        // Additional check: verify senderr stays low after reset with no error
        @(posedge clk);
        #1;
        check_senderr(0, "senderr remains low after reset");
        
        // All tests passed
        $display("PASS: [REQ_03]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_05 =====
module tb_REQ_05;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;
    
    // Testbench control signals
    logic [7:0] data_in;
    logic [7:0] data_out;
    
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
    
    // Data bus connection
    assign data = wr ? data_in : 8'hZ;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Test variables
    logic [7:0] test_data;
    logic [7:0] expected_mosi;
    logic [7:0] expected_shift;
    logic [2:0] test_prescaller;
    logic [1:0] test_mode;
    logic test_lsb;
    integer bit_idx;
    integer test_count;
    
    // Task to reset DUT
    task reset_dut();
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            res_senderr = 0;
            miso = 0;
            prescaller = 3'b000;
            lsbfirst = 0;
            mode = 2'b00;
            data_in = 8'h00;
            repeat (2) @(posedge clk);
            rst = 0;
            @(posedge clk);
        end
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] data_val);
        begin
            @(negedge clk);
            data_in = data_val;
            wr = 1;
            @(negedge clk);
            wr = 0;
            data_in = 8'hZ;
        end
    endtask
    
    // Task to verify idle to busy transition and initial conditions
    task check_idle_to_busy(
        input [1:0] mode_val,
        input lsb_val,
        input [7:0] data_val
    );
        begin
            // Set configuration
            @(negedge clk);
            mode = mode_val;
            lsbfirst = lsb_val;
            prescaller = test_prescaller;
            
            // Write data
            write_data(data_val);
            
            // Wait for transition to busy
            @(posedge clk);
            @(posedge clk);
            
            // Check ss is asserted (low)
            if (ss !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] SS not asserted after data write for mode=%0d lsb=%0d", mode_val, lsb_val); end
            end
            
            // Check that we're in busy state by checking sck activity
            // Wait a few clock cycles and check sck toggles
            repeat (4) @(posedge clk);
            
            // Check first MOSI bit based on mode and bit order
            // For mode 0 and 2 (CPHA=0), first bit is available immediately
            // For mode 1 and 3 (CPHA=1), first bit is available after first sck edge
            
            // Calculate expected first bit
            if (lsb_val) begin
                expected_mosi[0] = data_val[0];
            end else begin
                expected_mosi[0] = data_val[7];
            end
            
            // Check MOSI for first bit
            if (mode_val[0] == 0) begin
                // CPHA=0: first bit on SS assertion
                if (mosi !== expected_mosi[0]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] First MOSI bit mismatch for mode=%0d lsb=%0d data=%02h expected=%b got=%b", 
                           mode_val, lsb_val, data_val, expected_mosi[0], mosi); end
                end
            end else begin
                // CPHA=1: first bit after first sck edge
                // Wait for first sck edge
                @(negedge sck);
                if (mosi !== expected_mosi[0]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] First MOSI bit mismatch for mode=%0d lsb=%0d data=%02h expected=%b got=%b", 
                           mode_val, lsb_val, data_val, expected_mosi[0], mosi); end
                end
            end
            
            // Wait for transaction to complete
            wait (ss === 1'b1);
            @(posedge clk);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 1;
        wr = 0;
        rd = 0;
        res_senderr = 0;
        miso = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        data_in = 8'h00;
        test_count = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test all mode and bit order combinations
        test_prescaller = 3'b001; // Use prescaler 1 for faster testing
        
        // Test mode 0, MSB first
        test_mode = 2'b00;
        test_lsb = 0;
        test_data = 8'hA5;
        check_idle_to_busy(test_mode, test_lsb, test_data);
        test_count++;
        
        // Test mode 0, LSB first
        test_mode = 2'b00;
        test_lsb = 1;
        test_data = 8'h5A;
        check_idle_to_busy(test_mode, test_lsb, test_data);
        test_count++;
        
        // Test mode 1, MSB first
        test_mode = 2'b01;
        test_lsb = 0;
        test_data = 8'hA5;
        check_idle_to_busy(test_mode, test_lsb, test_data);
        test_count++;
        
        // Test mode 1, LSB first
        test_mode = 2'b01;
        test_lsb = 1;
        test_data = 8'h5A;
        check_idle_to_busy(test_mode, test_lsb, test_data);
        test_count++;
        
        // Test mode 2, MSB first
        test_mode = 2'b10;
        test_lsb = 0;
        test_data = 8'hA5;
        check_idle_to_busy(test_mode, test_lsb, test_data);
        test_count++;
        
        // Test mode 2, LSB first
        test_mode = 2'b10;
        test_lsb = 1;
        test_data = 8'h5A;
        check_idle_to_busy(test_mode, test_lsb, test_data);
        test_count++;
        
        // Test mode 3, MSB first
        test_mode = 2'b11;
        test_lsb = 0;
        test_data = 8'hA5;
        check_idle_to_busy(test_mode, test_lsb, test_data);
        test_count++;
        
        // Test mode 3, LSB first
        test_mode = 2'b11;
        test_lsb = 1;
        test_data = 8'h5A;
        check_idle_to_busy(test_mode, test_lsb, test_data);
        test_count++;
        
        // Test idle with data (no write, just check idle state)
        reset_dut();
        @(negedge clk);
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] SS not deasserted in idle state"); end
        end
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] Buffer not empty in idle state"); end
        end
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_05]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_08 =====
module tb_REQ_08;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;
    
    // Testbench control
    logic [7:0] data_in;
    logic [7:0] data_out;
    logic data_drive;
    
    // Bidirectional data handling
    assign data = data_drive ? data_in : 8'hZ;
    
    // DUT instantiation
    spi_master #(
        .WORD_LEN(8),
        .PRESCALLER_SIZE(8)
    ) dut (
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
    task reset_dut();
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            res_senderr = 0;
            miso = 0;
            data_drive = 0;
            data_in = 8'h00;
            prescaller = 3'b001;
            lsbfirst = 0;
            mode = 2'b00;
            repeat (4) @(posedge clk);
            rst = 0;
            @(posedge clk);
        end
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] value);
        begin
            @(negedge clk);
            data_drive = 1;
            data_in = value;
            wr = 1;
            @(negedge clk);
            wr = 0;
            data_drive = 0;
        end
    endtask
    
    // Task to read data from DUT
    task read_data(output [7:0] value);
        begin
            @(negedge clk);
            rd = 1;
            @(negedge clk);
            rd = 0;
            value = data;
        end
    endtask
    
    // Task to wait for transmission completion
    task wait_for_completion();
        begin
            // Wait for busy state to complete
            wait (ss == 1'b1);
            // Wait for charreceived pulse
            @(posedge charreceived);
            @(negedge clk);
        end
    endtask
    
    // Task to check MOSI bit at specific clock phase
    task check_mosi_bit(input logic expected_bit, input string phase_desc);
        begin
            // Sample on opposite clock phase (falling edge for mode 0)
            @(negedge sck);
            if (mosi !== expected_bit) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] MOSI mismatch at %s: expected %b, got %b", phase_desc, expected_bit, mosi); end
            end
        end
    endtask
    
    // Test scenario 1: MSB first MOSI phase
    task test_msb_mosi_phase();
        logic [7:0] test_data;
        logic [7:0] received_data;
        integer i;
        begin
            $display("Testing MSB first MOSI phase...");
            reset_dut();
            
            // Configure for MSB first, mode 0
            lsbfirst = 0;
            mode = 2'b00;
            prescaller = 3'b001;
            
            // Write test data
            test_data = 8'b10110010;
            write_data(test_data);
            
            // Wait for transmission to start
            wait (ss == 1'b0);
            
            // Check each bit on opposite clock phase
            for (i = 7; i >= 0; i--) begin
                check_mosi_bit(test_data[i], $sformatf("MSB first bit %0d", i));
            end
            
            // Complete transmission
            wait_for_completion();
            
            // Verify received data
            read_data(received_data);
            if (received_data !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] MSB first received data mismatch: expected 00, got %h", received_data); end
            end
        end
    endtask
    
    // Test scenario 2: LSB first MOSI phase
    task test_lsb_mosi_phase();
        logic [7:0] test_data;
        logic [7:0] received_data;
        integer i;
        begin
            $display("Testing LSB first MOSI phase...");
            reset_dut();
            
            // Configure for LSB first, mode 0
            lsbfirst = 1;
            mode = 2'b00;
            prescaller = 3'b001;
            
            // Write test data
            test_data = 8'b11001011;
            write_data(test_data);
            
            // Wait for transmission to start
            wait (ss == 1'b0);
            
            // Check each bit on opposite clock phase
            for (i = 0; i < 8; i++) begin
                check_mosi_bit(test_data[i], $sformatf("LSB first bit %0d", i));
            end
            
            // Complete transmission
            wait_for_completion();
            
            // Verify received data
            read_data(received_data);
            if (received_data !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] LSB first received data mismatch: expected 00, got %h", received_data); end
            end
        end
    endtask
    
    // Test scenario 3: Word complete with data capture
    task test_word_complete();
        logic [7:0] received_data;
        logic [7:0] expected_data;
        integer i;
        begin
            $display("Testing word complete with data capture...");
            reset_dut();
            
            // Configure for MSB first, mode 0
            lsbfirst = 0;
            mode = 2'b00;
            prescaller = 3'b001;
            
            // Write test data
            write_data(8'hA5);
            
            // Wait for transmission to start
            wait (ss == 1'b0);
            
            // Provide MISO data during transmission
            expected_data = 8'h5A;
            for (i = 7; i >= 0; i--) begin
                @(negedge sck);
                miso = expected_data[i];
            end
            
            // Complete transmission
            wait_for_completion();
            
            // Verify received data
            read_data(received_data);
            if (received_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Word complete data capture mismatch: expected %h, got %h", expected_data, received_data); end
            end
        end
    endtask
    
    // Test scenario 4: Word complete with no more data
    task test_word_complete_no_more_data();
        logic [7:0] received_data;
        logic [7:0] expected_data;
        integer i;
        begin
            $display("Testing word complete with no more data...");
            reset_dut();
            
            // Configure for MSB first, mode 0
            lsbfirst = 0;
            mode = 2'b00;
            prescaller = 3'b001;
            
            // Write test data
            write_data(8'h3C);
            
            // Wait for transmission to start
            wait (ss == 1'b0);
            
            // Provide MISO data
            expected_data = 8'hC3;
            for (i = 7; i >= 0; i--) begin
                @(negedge sck);
                miso = expected_data[i];
            end
            
            // Wait for completion
            wait_for_completion();
            
            // Verify SS is deasserted (high)
            if (ss !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS not deasserted after word complete with no more data"); end
            end
            
            // Verify buffempty is high (no more data)
            if (buffempty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] buffempty not high after word complete with no more data"); end
            end
            
            // Verify received data
            read_data(received_data);
            if (received_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] No more data received mismatch: expected %h, got %h", expected_data, received_data); end
            end
        end
    endtask
    
    // Test scenario 5: Word complete with queued data
    task test_word_complete_queued_data();
        logic [7:0] received_data1, received_data2;
        logic [7:0] expected_data1, expected_data2;
        integer i;
        begin
            $display("Testing word complete with queued data...");
            reset_dut();
            
            // Configure for MSB first, mode 0
            lsbfirst = 0;
            mode = 2'b00;
            prescaller = 3'b001;
            
            // Write first data
            write_data(8'h12);
            
            // Wait for transmission to start
            wait (ss == 1'b0);
            
            // Queue second data during first transmission
            write_data(8'h34);
            
            // Provide MISO data for first word
            expected_data1 = 8'hAB;
            for (i = 7; i >= 0; i--) begin
                @(negedge sck);
                miso = expected_data1[i];
            end
            
            // Wait for first word completion
            wait_for_completion();
            
            // Verify SS remains low (more data queued)
            if (ss !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS deasserted prematurely with queued data"); end
            end
            
            // Verify first received data
            read_data(received_data1);
            if (received_data1 !== expected_data1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] First queued data received mismatch: expected %h, got %h", expected_data1, received_data1); end
            end
            
            // Provide MISO data for second word
            expected_data2 = 8'hCD;
            for (i = 7; i >= 0; i--) begin
                @(negedge sck);
                miso = expected_data2[i];
            end
            
            // Wait for second word completion
            wait_for_completion();
            
            // Verify SS is deasserted after second word
            if (ss !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS not deasserted after final queued data"); end
            end
            
            // Verify second received data
            read_data(received_data2);
            if (received_data2 !== expected_data2) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Second queued data received mismatch: expected %h, got %h", expected_data2, received_data2); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 1;
        wr = 0;
        rd = 0;
        res_senderr = 0;
        miso = 0;
        data_drive = 0;
        data_in = 8'h00;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        
        // Run all test scenarios
        test_msb_mosi_phase();
        test_lsb_mosi_phase();
        test_word_complete();
        test_word_complete_no_more_data();
        test_word_complete_queued_data();
        
        // All tests passed
        $display("PASS: [REQ_08]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_09 =====
module tb_REQ_09;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;
    
    // Testbench control signals
    logic [7:0] data_drive;
    logic data_enable;
    
    // Bidirectional data handling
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
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to reset DUT
    task reset_dut();
        rst = 1;
        wr = 0;
        rd = 0;
        res_senderr = 0;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        data_enable = 0;
        data_drive = 8'h00;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] value);
        data_enable = 1;
        data_drive = value;
        wr = 1;
        @(posedge clk);
        #1;
        wr = 0;
        data_enable = 0;
    endtask
    
    // Task to read data from DUT
    task read_data();
        rd = 1;
        @(posedge clk);
        #1;
        rd = 0;
    endtask
    
    // Task to wait for transmission completion
    task wait_for_completion();
        // Wait for busy state to complete
        wait (ss == 1'b0);
        wait (ss == 1'b1);
        #1;
    endtask
    
    // Task to check charreceived toggling
    task check_charreceived_toggle(input logic expected_value, input string test_name);
        if (charreceived !== expected_value) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] %s - charreceived expected %b, got %b", test_name, expected_value, charreceived); end
        end
    endtask
    
    // Task to check buffempty
    task check_buffempty(input logic expected_value, input string test_name);
        if (buffempty !== expected_value) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] %s - buffempty expected %b, got %b", test_name, expected_value, buffempty); end
        end
    endtask
    
    // Test 1: char_received_toggle - Verify charreceived toggles on word completion
    task test_char_received_toggle();
        logic initial_char;
        logic after_char;
        
        $display("Starting test: char_received_toggle");
        reset_dut();
        
        // Initial state check
        initial_char = charreceived;
        check_buffempty(1'b1, "initial buffempty");
        
        // Write data and wait for completion
        write_data(8'hA5);
        check_buffempty(1'b0, "buffempty after write");
        
        // Wait for transmission to complete
        wait_for_completion();
        
        // Check charreceived toggled
        after_char = charreceived;
        if (after_char === initial_char) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] char_received_toggle - charreceived did not toggle after completion"); end
        end
        
        // Check buffempty is high again
        check_buffempty(1'b1, "buffempty after completion");
        
        $display("Test char_received_toggle passed");
    endtask
    
    // Test 2: completion_with_unread_character - Verify charreceived doesn't toggle if previous char not read
    task test_completion_with_unread_character();
        logic char_before;
        logic char_after;
        
        $display("Starting test: completion_with_unread_character");
        reset_dut();
        
        // First transmission
        write_data(8'h55);
        wait_for_completion();
        
        // Capture charreceived state after first completion
        char_before = charreceived;
        
        // Second transmission without reading
        write_data(8'hAA);
        wait_for_completion();
        
        // Check charreceived did NOT toggle
        char_after = charreceived;
        if (char_after !== char_before) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] completion_with_unread_character - charreceived toggled with unread character"); end
        end
        
        $display("Test completion_with_unread_character passed");
    endtask
    
    // Test 3: read_clears_char - Verify read event acknowledges pending character
    task test_read_clears_char();
        logic char_before_read;
        logic char_after_read;
        
        $display("Starting test: read_clears_char");
        reset_dut();
        
        // Complete a transmission
        write_data(8'h3C);
        wait_for_completion();
        
        // Capture charreceived before read
        char_before_read = charreceived;
        
        // Read the data
        read_data();
        
        // Check charreceived toggled after read
        char_after_read = charreceived;
        if (char_after_read === char_before_read) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] read_clears_char - charreceived did not toggle after read"); end
        end
        
        // Now complete another transmission and verify charreceived toggles
        write_data(8'hC3);
        wait_for_completion();
        
        // charreceived should toggle now since previous was read
        if (charreceived === char_after_read) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] read_clears_char - charreceived did not toggle after read and new completion"); end
        end
        
        $display("Test read_clears_char passed");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        wr = 0;
        rd = 0;
        res_senderr = 0;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        data_enable = 0;
        data_drive = 8'h00;
        
        // Run tests
        test_char_received_toggle();
        test_completion_with_unread_character();
        test_read_clears_char();
        
        // All tests passed
        $display("PASS: [REQ_09]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_09] Testbench timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module spi_master_combined_tb;
    tb_REQ_02 u_REQ_02();
    tb_REQ_03 u_REQ_03();
    tb_REQ_05 u_REQ_05();
    tb_REQ_08 u_REQ_08();
    tb_REQ_09 u_REQ_09();

    initial begin
        wait (u_REQ_02.__req_done && u_REQ_03.__req_done && u_REQ_05.__req_done && u_REQ_08.__req_done && u_REQ_09.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
