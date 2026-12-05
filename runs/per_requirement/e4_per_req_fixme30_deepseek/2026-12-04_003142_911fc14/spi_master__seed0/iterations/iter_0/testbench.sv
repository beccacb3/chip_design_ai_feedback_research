`timescale 1ns/1ps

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
    
    // Data bus connection
    assign data = wr ? data_in : 8'hZ;
    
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
            prescaller = 3'b000;
            lsbfirst = 0;
            mode = 2'b00;
            data_in = 8'h00;
            @(negedge clk);
            rst = 0;
            @(negedge clk);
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
    
    // Task to check idle to busy transition
    task check_idle_to_busy(input [2:0] presc, input lsbf, input [1:0] mode_val, input [7:0] test_data);
        begin
            // Wait for busy state (ss asserted)
            @(negedge clk);
            if (ss !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] SS not asserted after data write"); end
            end
            
            // Check that sck is generated (not constant)
            // Check first MOSI bit based on mode and bit order
            if (mode_val[1] == 1'b0) begin
                // CPOL = 0, sck starts low
                if (sck !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] SCK not low for mode %0d", mode_val); end
                end
            end else begin
                // CPOL = 1, sck starts high
                if (sck !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] SCK not high for mode %0d", mode_val); end
                end
            end
            
            // Check first MOSI bit
            if (lsbf == 1'b1) begin
                // LSB first
                if (mosi !== test_data[0]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] MOSI not LSB for mode %0d, lsbfirst=%0d", mode_val, lsbf); end
                end
            end else begin
                // MSB first
                if (mosi !== test_data[7]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] MOSI not MSB for mode %0d, lsbfirst=%0d", mode_val, lsbf); end
                end
            end
            
            // Check buffempty is deasserted (buffer has data)
            if (buffempty !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] buffempty not deasserted after data write"); end
            end
        end
    endtask
    
    // Task to wait for transmission completion
    task wait_for_completion();
        begin
            // Wait for ss to go high (idle state)
            wait(ss === 1'b1);
            @(negedge clk);
        end
    endtask
    
    // Task to test a specific mode and bit order combination
    task test_mode_combination(input [2:0] presc, input lsbf, input [1:0] mode_val, input [7:0] test_data);
        begin
            // Reset DUT
            reset_dut();
            
            // Configure parameters
            prescaller = presc;
            lsbfirst = lsbf;
            mode = mode_val;
            
            // Write data
            write_data(test_data);
            
            // Check idle to busy transition
            check_idle_to_busy(presc, lsbf, mode_val, test_data);
            
            // Wait for transmission to complete
            wait_for_completion();
            
            // Check that we returned to idle
            if (ss !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] SS not deasserted after transmission for mode %0d, lsbfirst=%0d", mode_val, lsbf); end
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
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        data_in = 8'h00;
        
        // Wait for reset
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test idle_with_data scenario
        // Test mode 0, MSB first
        test_mode_combination(3'b000, 1'b0, 2'b00, 8'hA5);
        
        // Test mode 0, LSB first
        test_mode_combination(3'b000, 1'b1, 2'b00, 8'h5A);
        
        // Test mode 1, MSB first
        test_mode_combination(3'b001, 1'b0, 2'b01, 8'hA5);
        
        // Test mode 1, LSB first
        test_mode_combination(3'b001, 1'b1, 2'b01, 8'h5A);
        
        // Test mode 2, MSB first
        test_mode_combination(3'b010, 1'b0, 2'b10, 8'hA5);
        
        // Test mode 2, LSB first
        test_mode_combination(3'b010, 1'b1, 2'b10, 8'h5A);
        
        // Test mode 3, MSB first
        test_mode_combination(3'b011, 1'b0, 2'b11, 8'hA5);
        
        // Test mode 3, LSB first
        test_mode_combination(3'b011, 1'b1, 2'b11, 8'h5A);
        
        // Test with different prescaler values
        test_mode_combination(3'b100, 1'b0, 2'b00, 8'hA5);
        test_mode_combination(3'b101, 1'b1, 2'b01, 8'h5A);
        test_mode_combination(3'b110, 1'b0, 2'b10, 8'hA5);
        test_mode_combination(3'b111, 1'b1, 2'b11, 8'h5A);
        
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

// ===== Requirement Group: REQ_07 =====
module tb_REQ_07;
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
    logic [7:0] data_in;
    logic [7:0] data_out;
    logic [7:0] expected_rx;
    logic [7:0] expected_tx;
    logic [7:0] shift_reg_out;
    logic [7:0] shift_reg_in;
    integer bit_count;
    integer error_count;
    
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
    
    // Task to reset DUT
    task reset_dut();
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            prescaller = 3'b001;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            res_senderr = 0;
            data_in = 8'h00;
            @(negedge clk);
            rst = 0;
            @(negedge clk);
        end
    endtask
    
    // Task to wait for busy state
    task wait_for_busy();
        begin
            // Wait for ss to go low indicating busy state
            wait(ss == 0);
            @(negedge clk);
        end
    endtask
    
    // Task to wait for transmission complete
    task wait_for_complete();
        begin
            // Wait for ss to go high indicating idle
            wait(ss == 1);
            @(negedge clk);
        end
    endtask
    
    // Task to perform write operation
    task write_data(input [7:0] data_val);
        begin
            @(negedge clk);
            data_in = data_val;
            wr = 1;
            @(negedge clk);
            wr = 0;
            data_in = 8'h00;
        end
    endtask
    
    // Task to read received data
    task read_data(output [7:0] data_val);
        begin
            @(negedge clk);
            rd = 1;
            @(negedge clk);
            data_val = data;
            rd = 0;
        end
    endtask
    
    // Task to verify MISO shifting for MSB first
    task check_msb_shift(input [7:0] tx_data, input [7:0] rx_data);
        begin
            integer i;
            logic [7:0] expected_mosi;
            logic [7:0] expected_miso;
            
            expected_mosi = tx_data;
            expected_miso = rx_data;
            
            // Wait for busy state
            wait_for_busy();
            
            // Monitor each bit transmission
            for (i = 0; i < 8; i++) begin
                // Wait for appropriate clock phase based on mode
                if (mode[1] == 0) begin
                    // CPOL=0: sample on rising edge
                    @(posedge sck);
                    #1;
                    // Check MOSI output
                    if (mosi !== expected_mosi[7-i]) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] MSB first MOSI bit %0d mismatch: expected %b, got %b", 
                               i, expected_mosi[7-i], mosi); end
                    end
                    // Drive MISO
                    miso = expected_miso[7-i];
                    #1;
                    // Check shift register behavior via next bit
                    @(negedge sck);
                end else begin
                    // CPOL=1: sample on falling edge
                    @(negedge sck);
                    #1;
                    // Check MOSI output
                    if (mosi !== expected_mosi[7-i]) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] MSB first MOSI bit %0d mismatch: expected %b, got %b", 
                               i, expected_mosi[7-i], mosi); end
                    end
                    // Drive MISO
                    miso = expected_miso[7-i];
                    #1;
                    @(posedge sck);
                end
            end
            
            // Wait for completion
            wait_for_complete();
            
            // Read received data
            read_data(data_out);
            
            // Verify received data
            if (data_out !== rx_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] MSB first received data mismatch: expected %h, got %h", 
                       rx_data, data_out); end
            end
        end
    endtask
    
    // Task to verify MISO shifting for LSB first
    task check_lsb_shift(input [7:0] tx_data, input [7:0] rx_data);
        begin
            integer i;
            logic [7:0] expected_mosi;
            logic [7:0] expected_miso;
            
            expected_mosi = tx_data;
            expected_miso = rx_data;
            
            // Wait for busy state
            wait_for_busy();
            
            // Monitor each bit transmission
            for (i = 0; i < 8; i++) begin
                // Wait for appropriate clock phase based on mode
                if (mode[1] == 0) begin
                    // CPOL=0: sample on rising edge
                    @(posedge sck);
                    #1;
                    // Check MOSI output
                    if (mosi !== expected_mosi[i]) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] LSB first MOSI bit %0d mismatch: expected %b, got %b", 
                               i, expected_mosi[i], mosi); end
                    end
                    // Drive MISO
                    miso = expected_miso[i];
                    #1;
                    @(negedge sck);
                end else begin
                    // CPOL=1: sample on falling edge
                    @(negedge sck);
                    #1;
                    // Check MOSI output
                    if (mosi !== expected_mosi[i]) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] LSB first MOSI bit %0d mismatch: expected %b, got %b", 
                               i, expected_mosi[i], mosi); end
                    end
                    // Drive MISO
                    miso = expected_miso[i];
                    #1;
                    @(posedge sck);
                end
            end
            
            // Wait for completion
            wait_for_complete();
            
            // Read received data
            read_data(data_out);
            
            // Verify received data
            if (data_out !== rx_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] LSB first received data mismatch: expected %h, got %h", 
                       rx_data, data_out); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        error_count = 0;
        
        // Test 1: MSB first, MISO = 0
        reset_dut();
        lsbfirst = 0;
        mode = 2'b00;  // CPOL=0, CPHA=0
        prescaller = 3'b001;
        expected_tx = 8'hA5;
        expected_rx = 8'h00;
        write_data(expected_tx);
        check_msb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] MSB shift MISO=0 test completed");
        
        // Test 2: MSB first, MISO = 1
        reset_dut();
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b001;
        expected_tx = 8'h5A;
        expected_rx = 8'hFF;
        write_data(expected_tx);
        check_msb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] MSB shift MISO=1 test completed");
        
        // Test 3: LSB first, MISO = 0
        reset_dut();
        lsbfirst = 1;
        mode = 2'b00;
        prescaller = 3'b001;
        expected_tx = 8'hA5;
        expected_rx = 8'h00;
        write_data(expected_tx);
        check_lsb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] LSB shift MISO=0 test completed");
        
        // Test 4: LSB first, MISO = 1
        reset_dut();
        lsbfirst = 1;
        mode = 2'b00;
        prescaller = 3'b001;
        expected_tx = 8'h5A;
        expected_rx = 8'hFF;
        write_data(expected_tx);
        check_lsb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] LSB shift MISO=1 test completed");
        
        // Test 5: MSB first with different SPI mode (CPOL=1)
        reset_dut();
        lsbfirst = 0;
        mode = 2'b10;  // CPOL=1, CPHA=0
        prescaller = 3'b001;
        expected_tx = 8'h3C;
        expected_rx = 8'hC3;
        write_data(expected_tx);
        check_msb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] MSB shift with CPOL=1 test completed");
        
        // Test 6: LSB first with different SPI mode (CPOL=1)
        reset_dut();
        lsbfirst = 1;
        mode = 2'b10;  // CPOL=1, CPHA=0
        prescaller = 3'b001;
        expected_tx = 8'hC3;
        expected_rx = 8'h3C;
        write_data(expected_tx);
        check_lsb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] LSB shift with CPOL=1 test completed");
        
        // Test 7: MSB first with CPHA=1
        reset_dut();
        lsbfirst = 0;
        mode = 2'b01;  // CPOL=0, CPHA=1
        prescaller = 3'b001;
        expected_tx = 8'hAA;
        expected_rx = 8'h55;
        write_data(expected_tx);
        check_msb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] MSB shift with CPHA=1 test completed");
        
        // Test 8: LSB first with CPHA=1
        reset_dut();
        lsbfirst = 1;
        mode = 2'b11;  // CPOL=1, CPHA=1
        prescaller = 3'b001;
        expected_tx = 8'h55;
        expected_rx = 8'hAA;
        write_data(expected_tx);
        check_lsb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] LSB shift with CPHA=1 test completed");
        
        // Test 9: MSB first with different prescaler
        reset_dut();
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b010;  // Different prescaler
        expected_tx = 8'hF0;
        expected_rx = 8'h0F;
        write_data(expected_tx);
        check_msb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] MSB shift with different prescaler test completed");
        
        // Test 10: LSB first with different prescaler
        reset_dut();
        lsbfirst = 1;
        mode = 2'b00;
        prescaller = 3'b011;  // Different prescaler
        expected_tx = 8'h0F;
        expected_rx = 8'hF0;
        write_data(expected_tx);
        check_lsb_shift(expected_tx, expected_rx);
        $display("PASS: [REQ_07] LSB shift with different prescaler test completed");
        
        // All tests passed
        $display("PASS: [REQ_07]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_07] Test timeout"); end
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
    
    // Testbench signals
    logic [7:0] data_in;
    logic [7:0] data_out;
    logic [7:0] expected_mosi;
    logic [7:0] received_data;
    logic [7:0] shift_reg;
    int bit_count;
    logic sck_prev;
    logic sck_edge;
    logic capture_edge;
    logic [7:0] prescaler_val;
    logic [7:0] prescaler_cnt;
    logic sck_int;
    logic [7:0] prescdemux;
    logic [7:0] prescallerint;
    logic [1:0] modeint;
    logic lsbfirstint;
    logic [7:0] input_buffer;
    logic [7:0] output_buffer;
    logic inbufffullp, inbufffulln;
    logic state;
    logic charreceivedp, charreceivedn;
    logic mosi_int;
    
    // Assign data bus
    assign data = wr ? data_in : 8'hZ;
    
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
    
    // Task to initialize
    task initialize();
        rst = 1;
        wr = 0;
        rd = 0;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        data_in = 8'h00;
        #20;
        rst = 0;
        #10;
    endtask
    
    // Task to write data
    task write_data(input [7:0] data_val);
        @(negedge clk);
        data_in = data_val;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_in = 8'hZ;
    endtask
    
    // Task to read data
    task read_data();
        @(negedge clk);
        rd = 1;
        @(negedge clk);
        rd = 0;
    endtask
    
    // Task to wait for transmission complete
    task wait_for_complete();
        // Wait for busy state to end
        wait (ss == 1'b1);
        #20;
    endtask
    
    // Task to check MOSI during transmission
    task check_mosi_phase(input [7:0] expected_data, input logic lsb_first);
        int i;
        logic [7:0] expected_bit;
        
        // Wait for transmission to start
        wait (ss == 1'b0);
        #10;
        
        // Check each bit
        for (i = 0; i < 8; i++) begin
            // Determine expected bit
            if (lsb_first)
                expected_bit = expected_data[i];
            else
                expected_bit = expected_data[7-i];
            
            // Wait for capture edge (opposite phase)
            @(negedge sck);
            #5;
            if (mosi !== expected_bit) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] MOSI bit %0d mismatch: expected %b, got %b", i, expected_bit, mosi); end
            end
            @(posedge sck);
        end
    endtask
    
    // Task to simulate slave response
    task slave_response(input [7:0] response_data, input logic lsb_first);
        int i;
        logic [7:0] response_bit;
        
        // Wait for transmission to start
        wait (ss == 1'b0);
        #10;
        
        // Provide response data
        for (i = 0; i < 8; i++) begin
            if (lsb_first)
                response_bit = response_data[i];
            else
                response_bit = response_data[7-i];
            
            @(negedge sck);
            #2;
            miso = response_bit;
            @(posedge sck);
        end
        miso = 0;
    endtask
    
    // Test 1: MSB first MOSI phase
    task test_msb_mosi_phase();
        logic [7:0] test_data;
        
        $display("Testing MSB first MOSI phase...");
        initialize();
        
        // Configure for MSB first, mode 0
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b001;
        
        // Write test data
        test_data = 8'hA5;
        write_data(test_data);
        
        // Check MOSI bits
        check_mosi_phase(test_data, 0);
        
        // Wait for completion
        wait_for_complete();
        
        // Verify SS deasserted
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS not deasserted after transmission complete"); end
        end
        
        // Verify return to idle
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Buffer not empty after transmission"); end
        end
    endtask
    
    // Test 2: LSB first MOSI phase
    task test_lsb_mosi_phase();
        logic [7:0] test_data;
        
        $display("Testing LSB first MOSI phase...");
        initialize();
        
        // Configure for LSB first, mode 0
        lsbfirst = 1;
        mode = 2'b00;
        prescaller = 3'b001;
        
        // Write test data
        test_data = 8'h5A;
        write_data(test_data);
        
        // Check MOSI bits
        check_mosi_phase(test_data, 1);
        
        // Wait for completion
        wait_for_complete();
        
        // Verify SS deasserted
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS not deasserted after transmission complete"); end
        end
    endtask
    
    // Test 3: Word complete with data capture
    task test_word_complete();
        logic [7:0] test_data;
        logic [7:0] slave_data;
        
        $display("Testing word complete with data capture...");
        initialize();
        
        // Configure for MSB first, mode 0
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b001;
        
        // Write test data
        test_data = 8'hA5;
        slave_data = 8'h3C;
        write_data(test_data);
        
        // Start slave response in parallel
        fork
            slave_response(slave_data, 0);
        join_none
        
        // Wait for transmission complete
        wait_for_complete();
        
        // Read received data
        read_data();
        #10;
        
        // Check received data
        if (data !== slave_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Received data mismatch: expected %h, got %h", slave_data, data); end
        end
        
        // Check charreceived
        if (charreceived !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] charreceived not asserted after word complete"); end
        end
    endtask
    
    // Test 4: Word complete with no more data
    task test_word_complete_no_more_data();
        logic [7:0] test_data;
        
        $display("Testing word complete with no more data...");
        initialize();
        
        // Configure for MSB first, mode 0
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b001;
        
        // Write single byte
        test_data = 8'h55;
        write_data(test_data);
        
        // Wait for transmission complete
        wait_for_complete();
        
        // Verify SS deasserted
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS not deasserted when no more data"); end
        end
        
        // Verify buffer empty
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Buffer should be empty after single transmission"); end
        end
        
        // Verify idle state
        #20;
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Module not returned to idle state"); end
        end
    endtask
    
    // Test 5: Word complete with queued data
    task test_word_complete_queued_data();
        logic [7:0] test_data1, test_data2;
        
        $display("Testing word complete with queued data...");
        initialize();
        
        // Configure for MSB first, mode 0
        lsbfirst = 0;
        mode = 2'b00;
        prescaller = 3'b001;
        
        // Write first byte
        test_data1 = 8'hAA;
        write_data(test_data1);
        
        // Wait for transmission to start
        wait (ss == 1'b0);
        #10;
        
        // Write second byte while busy
        test_data2 = 8'h55;
        write_data(test_data2);
        
        // Wait for first transmission to complete
        wait_for_complete();
        
        // Check if second transmission starts
        #20;
        if (ss !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS not asserted for queued data transmission"); end
        end
        
        // Wait for second transmission to complete
        wait_for_complete();
        
        // Verify SS deasserted after all data sent
        if (ss !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS not deasserted after all queued data sent"); end
        end
        
        // Verify buffer empty
        if (buffempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Buffer not empty after all queued data sent"); end
        end
    endtask
    
    // Test all SPI modes
    task test_all_spi_modes();
        logic [7:0] test_data;
        logic [1:0] mode_val;
        
        $display("Testing all SPI modes...");
        
        for (int m = 0; m < 4; m++) begin
            mode_val = m[1:0];
            initialize();
            
            // Configure
            lsbfirst = 0;
            mode = mode_val;
            prescaller = 3'b001;
            
            // Write test data
            test_data = 8'hA5;
            write_data(test_data);
            
            // Check MOSI bits
            check_mosi_phase(test_data, 0);
            
            // Wait for completion
            wait_for_complete();
            
            // Verify SS deasserted
            if (ss !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS not deasserted in mode %0d", m); end
            end
        end
    endtask
    
    // Test different prescaler values
    task test_prescalers();
        logic [7:0] test_data;
        
        $display("Testing different prescaler values...");
        
        for (int p = 0; p < 8; p++) begin
            initialize();
            
            // Configure
            lsbfirst = 0;
            mode = 2'b00;
            prescaller = p[2:0];
            
            // Write test data
            test_data = 8'hA5;
            write_data(test_data);
            
            // Check MOSI bits
            check_mosi_phase(test_data, 0);
            
            // Wait for completion
            wait_for_complete();
            
            // Verify SS deasserted
            if (ss !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] SS not deasserted with prescaler %0d", p); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Run all tests
        test_msb_mosi_phase();
        test_lsb_mosi_phase();
        test_word_complete();
        test_word_complete_no_more_data();
        test_word_complete_queued_data();
        test_all_spi_modes();
        test_prescalers();
        
        $display("PASS: [REQ_08]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_08] Testbench timeout"); end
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
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        data_enable = 0;
        data_drive = 8'h00;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] value);
        @(negedge clk);
        data_enable = 1;
        data_drive = value;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_enable = 0;
    endtask
    
    // Task to wait for transmission completion
    task wait_for_transmission();
        // Wait for busy state to complete
        wait (ss == 1'b0);
        wait (ss == 1'b1);
        @(negedge clk);
    endtask
    
    // Test read_active scenario
    task test_read_active();
        logic [7:0] expected_data;
        
        // Reset DUT
        reset_dut();
        
        // Write data to DUT
        write_data(8'hA5);
        
        // Wait for transmission to complete
        wait_for_transmission();
        
        // Wait for charreceived to be asserted
        wait (charreceived == 1'b1);
        @(negedge clk);
        
        // Assert read and check data output
        expected_data = 8'hA5;
        @(negedge clk);
        rd = 1;
        #1; // Small delay for output to settle
        if (data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_10] Read active: data output = %h, expected %h", data, expected_data); end
        end
        @(negedge clk);
        rd = 0;
        @(negedge clk);
    endtask
    
    // Test read_inactive scenario
    task test_read_inactive();
        logic [7:0] expected_data;
        
        // Reset DUT
        reset_dut();
        
        // Write data to DUT
        write_data(8'h5A);
        
        // Wait for transmission to complete
        wait_for_transmission();
        
        // Wait for charreceived to be asserted
        wait (charreceived == 1'b1);
        @(negedge clk);
        
        // Check data is high-impedance when read is not asserted
        expected_data = 8'h5A;
        @(negedge clk);
        rd = 0;
        #1; // Small delay for output to settle
        if (data !== 8'hZ) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_10] Read inactive: data output = %h, expected high-impedance", data); end
        end
        @(negedge clk);
        
        // Also verify data becomes available when read is asserted
        rd = 1;
        #1;
        if (data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_10] Read inactive then active: data output = %h, expected %h", data, expected_data); end
        end
        @(negedge clk);
        rd = 0;
        @(negedge clk);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 0;
        wr = 0;
        rd = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        data_enable = 0;
        data_drive = 8'h00;
        
        // Run tests
        test_read_active();
        test_read_inactive();
        
        // All tests passed
        $display("PASS: [REQ_10]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_10] Testbench timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module spi_master_combined_tb;
    tb_REQ_05 u_REQ_05();
    tb_REQ_07 u_REQ_07();
    tb_REQ_08 u_REQ_08();
    tb_REQ_10 u_REQ_10();

    initial begin
        wait (u_REQ_05.__req_done && u_REQ_07.__req_done && u_REQ_08.__req_done && u_REQ_10.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
