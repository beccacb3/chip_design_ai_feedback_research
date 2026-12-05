`timescale 1ns/1ps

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
    task write_data(input [7:0] write_val);
        begin
            @(negedge clk);
            data_enable = 1;
            data_drive = write_val;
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
            @(negedge clk);
            #1;
            if (senderr !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_03] %s - senderr = %b, expected %b", check_name, senderr, expected); end
            end
        end
    endtask
    
    // Task to wait for transmission to complete
    task wait_for_idle();
        begin
            // Wait for senderr to be cleared and buffempty to be set
            wait (buffempty === 1'b1);
            @(negedge clk);
            #1;
        end
    endtask
    
    // Test scenario: write_when_full
    task test_write_when_full();
        begin
            $display("Starting test: write_when_full");
            
            // Reset DUT
            reset_dut();
            
            // Verify senderr is 0 after reset
            check_senderr(0, "after reset");
            
            // Write first data to fill buffer
            write_data(8'hA5);
            
            // Wait for transmission to start and buffer to be full
            @(negedge clk);
            #1;
            
            // Attempt to write while buffer is full
            write_data(8'h5A);
            
            // Check that senderr is asserted
            check_senderr(1, "write when full");
            
            // Wait for transmission to complete
            wait_for_idle();
            
            // Check senderr is still asserted (not auto-cleared)
            check_senderr(1, "senderr persists after transmission");
        end
    endtask
    
    // Test scenario: clear_error
    task test_clear_error();
        begin
            $display("Starting test: clear_error");
            
            // Reset DUT
            reset_dut();
            
            // Write first data to fill buffer
            write_data(8'hA5);
            
            // Wait for transmission to start
            @(negedge clk);
            #1;
            
            // Attempt to write while buffer is full
            write_data(8'h5A);
            
            // Check that senderr is asserted
            check_senderr(1, "write when full");
            
            // Assert res_senderr to clear error
            @(negedge clk);
            res_senderr = 1;
            @(posedge clk);
            #1;
            res_senderr = 0;
            
            // Check that senderr is cleared
            check_senderr(0, "after res_senderr");
            
            // Wait for transmission to complete
            wait_for_idle();
            
            // Verify senderr remains 0
            check_senderr(0, "after transmission with cleared error");
        end
    endtask
    
    // Test scenario: reset_clear_error
    task test_reset_clear_error();
        begin
            $display("Starting test: reset_clear_error");
            
            // Reset DUT
            reset_dut();
            
            // Write first data to fill buffer
            write_data(8'hA5);
            
            // Wait for transmission to start
            @(negedge clk);
            #1;
            
            // Attempt to write while buffer is full
            write_data(8'h5A);
            
            // Check that senderr is asserted
            check_senderr(1, "write when full");
            
            // Assert reset to clear error
            @(negedge clk);
            rst = 1;
            @(posedge clk);
            #1;
            rst = 0;
            
            // Check that senderr is cleared by reset
            check_senderr(0, "after reset");
            
            // Wait for any ongoing transmission to complete
            wait_for_idle();
            
            // Verify senderr remains 0
            check_senderr(0, "after transmission with reset error");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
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
        
        // Wait for initial reset
        #20;
        
        // Run all test scenarios
        test_write_when_full();
        test_clear_error();
        test_reset_clear_error();
        
        // All tests passed
        $display("PASS: [REQ_03]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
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
    
    // Data bus assignment
    assign data = wr ? data_in : 8'hZZ;
    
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
            miso = 1;
            prescaller = 3'b000;
            lsbfirst = 0;
            mode = 2'b00;
            data_in = 8'h00;
            @(posedge clk);
            #1;
            rst = 0;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] data_val);
        begin
            @(posedge clk);
            #1;
            data_in = data_val;
            wr = 1;
            @(posedge clk);
            #1;
            wr = 0;
            data_in = 8'hZZ;
        end
    endtask
    
    // Task to verify idle to busy transition
    task check_idle_to_busy(input [7:0] data_val, input [2:0] presc, input [1:0] mode_val, input lsb);
        begin
            // Setup configuration
            prescaller = presc;
            mode = mode_val;
            lsbfirst = lsb;
            
            // Write data
            write_data(data_val);
            
            // Check transition to busy
            #1;
            if (ss !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] Slave select not asserted after data write"); end
            end
            
            // Check prescaler captured
            if (dut.prescallerbuff !== presc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] Prescaler not captured correctly"); end
            end
            
            // Check mode captured
            if (dut.modeint !== mode_val) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] Mode not captured correctly"); end
            end
            
            // Check bit order captured
            if (dut.lsbfirstint !== lsb) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] Bit order not captured correctly"); end
            end
            
            // Check shift register loaded
            if (dut.shift_reg_out !== data_val) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] Shift register not loaded with input data"); end
            end
            
            // Check state is busy
            if (dut.state !== dut.state_busy) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] State not transitioned to busy"); end
            end
            
            // Check first MOSI bit based on mode and bit order
            if (lsb) begin
                expected_mosi = data_val[0];
            end else begin
                expected_mosi = data_val[7];
            end
            
            // For mode 0 and 2 (CPHA=0), MOSI is set immediately
            if (mode_val[0] == 0) begin
                if (mosi !== expected_mosi) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] First MOSI bit incorrect for mode %0d, lsb=%0d", mode_val, lsb); end
                end
            end
            // For mode 1 and 3 (CPHA=1), MOSI is set on first clock edge
            else begin
                // Wait for first clock edge
                @(posedge sck);
                #1;
                if (mosi !== expected_mosi) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] First MOSI bit incorrect for mode %0d, lsb=%0d", mode_val, lsb); end
                end
            end
        end
    endtask
    
    // Task to wait for transaction completion
    task wait_for_completion();
        begin
            // Wait for busy state to end
            wait (dut.state === dut.state_idle);
            #1;
        end
    endtask
    
    // Task to run test scenario
    task run_scenario(input [7:0] data_val, input [2:0] presc, input [1:0] mode_val, input lsb);
        begin
            reset_dut();
            check_idle_to_busy(data_val, presc, mode_val, lsb);
            wait_for_completion();
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Test idle_with_data scenario
        reset_dut();
        #10;
        if (dut.state !== dut.state_idle) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] Initial state not idle"); end
        end
        
        // Test mode 0, MSB first
        run_scenario(8'hA5, 3'b001, 2'b00, 0);
        
        // Test mode 0, LSB first
        run_scenario(8'h5A, 3'b010, 2'b00, 1);
        
        // Test mode 1, MSB first
        run_scenario(8'hA5, 3'b011, 2'b01, 0);
        
        // Test mode 1, LSB first
        run_scenario(8'h5A, 3'b100, 2'b01, 1);
        
        // Test mode 2, MSB first
        run_scenario(8'hA5, 3'b101, 2'b10, 0);
        
        // Test mode 2, LSB first
        run_scenario(8'h5A, 3'b110, 2'b10, 1);
        
        // Test mode 3, MSB first
        run_scenario(8'hA5, 3'b111, 2'b11, 0);
        
        // Test mode 3, LSB first
        run_scenario(8'h5A, 3'b001, 2'b11, 1);
        
        // Additional edge case: data with all ones
        run_scenario(8'hFF, 3'b010, 2'b00, 0);
        
        // Additional edge case: data with all zeros
        run_scenario(8'h00, 3'b010, 2'b00, 1);
        
        // Verify all tests passed
        $display("PASS: [REQ_05]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_05] Test timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module spi_master_combined_tb;
    tb_REQ_03 u_REQ_03();
    tb_REQ_05 u_REQ_05();

    initial begin
        wait (u_REQ_03.__req_done && u_REQ_05.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
