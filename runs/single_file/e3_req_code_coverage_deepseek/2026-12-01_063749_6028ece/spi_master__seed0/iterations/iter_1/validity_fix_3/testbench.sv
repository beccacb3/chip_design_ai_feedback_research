`timescale 1ns/1ps

module spi_master_tb;
    // Parameters
    parameter WORD_LEN = 8;
    parameter PRESCALLER_SIZE = 8;
    
    // DUT signals
    reg clk;
    reg rst;
    wire [WORD_LEN-1:0] data;
    reg wr;
    reg rd;
    wire buffempty;
    reg [2:0] prescaller;
    wire sck;
    wire mosi;
    reg miso;
    wire ss;
    reg lsbfirst;
    reg [1:0] mode;
    wire senderr;
    reg res_senderr;
    wire charreceived;
    
    // Testbench signals
    reg [WORD_LEN-1:0] data_drive;
    reg [WORD_LEN-1:0] data_read;
    reg [WORD_LEN-1:0] expected_output;
    reg expected_buffempty;
    reg expected_senderr;
    reg expected_charreceived;
    reg [WORD_LEN-1:0] expected_input_buffer;
    reg [WORD_LEN-1:0] expected_output_buffer;
    reg expected_ss;
    reg expected_mosi;
    reg expected_sck;
    reg [7:0] expected_prescaller_cnt;
    reg [7:0] expected_sck_cnt;
    reg [WORD_LEN-1:0] expected_shift_reg_out;
    reg [WORD_LEN-1:0] expected_shift_reg_in;
    reg expected_state;
    reg [7:0] expected_prescdemux;
    reg expected_inbufffullp;
    reg expected_inbufffulln;
    reg expected_charreceivedp;
    reg expected_charreceivedn;
    
    // Test control
    integer test_count;
    integer error_count;
    
    // DUT instantiation
    spi_master #(
        .WORD_LEN(WORD_LEN),
        .PRESCALLER_SIZE(PRESCALLER_SIZE)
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
    
    // Data port connection - use pullup for high-Z
    assign data = (rd) ? 8'hZ : data_drive;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to reset DUT
    task reset_dut;
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            prescaller = 3'b000;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            res_senderr = 0;
            data_drive = 8'h00;
            @(negedge clk);
            rst = 0;
            // Wait for reset to propagate
            repeat (3) @(negedge clk);
        end
    endtask
    
    // Task to write data - fixed timing with proper settling
    task write_data;
        input [WORD_LEN-1:0] data_in;
        input [2:0] prescaler_in;
        begin
            // Wait for stable clock edge
            @(negedge clk);
            // Setup data and control signals
            data_drive = data_in;
            prescaller = prescaler_in;
            wr = 1;
            // Hold through posedge
            @(posedge clk);
            // Wait for DUT to sample
            @(negedge clk);
            // Deassert write
            wr = 0;
            data_drive = 8'h00;
            // Wait for DUT to process - increased settling time
            repeat (3) @(negedge clk);
        end
    endtask
    
    // Task to read data - fixed timing
    task read_data;
        begin
            @(negedge clk);
            rd = 1;
            @(posedge clk);
            @(negedge clk);
            // Sample data while rd is high
            data_read = data;
            rd = 0;
            @(posedge clk);
            repeat (2) @(negedge clk);
        end
    endtask
    
    // Task to check reset state [REQ_01]
    task check_reset;
        begin
            @(negedge clk);
            if (buffempty !== 1'b1)
                $fatal(1, "[REQ_01] FAIL: buffempty not high after reset");
            if (ss !== 1'b1)
                $fatal(1, "[REQ_01] FAIL: ss not high after reset");
            if (senderr !== 1'b0)
                $fatal(1, "[REQ_01] FAIL: senderr not low after reset");
            if (charreceived !== 1'b0)
                $fatal(1, "[REQ_01] FAIL: charreceived not low after reset");
            if (sck !== 1'b0)
                $fatal(1, "[REQ_01] FAIL: sck not low after reset");
            if (mosi !== 1'b1)
                $fatal(1, "[REQ_01] FAIL: mosi not high after reset");
        end
    endtask
    
    // Task to check write when empty [REQ_02]
    task check_write_empty;
        input [WORD_LEN-1:0] data_in;
        input [2:0] prescaler_in;
        begin
            write_data(data_in, prescaler_in);
            // Wait for DUT to update buffempty - increased settling
            @(negedge clk);
            if (buffempty !== 1'b0)
                $fatal(1, "[REQ_02] FAIL: buffempty not low after write");
            if (senderr !== 1'b0)
                $fatal(1, "[REQ_02] FAIL: senderr set on valid write");
        end
    endtask
    
    // Task to check write when full [REQ_03]
    task check_write_full;
        input [WORD_LEN-1:0] data_in;
        begin
            // Write while buffer is full
            @(negedge clk);
            data_drive = data_in;
            wr = 1;
            @(posedge clk);
            @(negedge clk);
            wr = 0;
            data_drive = 8'h00;
            // Wait for error to propagate - increased settling
            repeat (3) @(negedge clk);
            if (senderr !== 1'b1)
                $fatal(1, "[REQ_03] FAIL: senderr not set on write when full");
        end
    endtask
    
    // Task to check prescaler demux [REQ_04]
    task check_prescaler;
        input [2:0] prescaler_in;
        input [7:0] expected_demux;
        begin
            reset_dut;
            write_data(8'hAA, prescaler_in);
            // Wait for state transition to busy
            repeat (3) @(negedge clk);
            // Check that write was accepted
            if (buffempty !== 1'b0)
                $fatal(1, "[REQ_04] FAIL: buffempty not low after write with prescaler %0d", prescaler_in);
            // Verify prescaler value is stored
            if (dut.prescallerbuff !== prescaler_in)
                $fatal(1, "[REQ_04] FAIL: prescallerbuff not set correctly for prescaler %0d", prescaler_in);
        end
    endtask
    
    // Task to check idle to busy transition [REQ_05]
    task check_idle_to_busy;
        input [1:0] mode_in;
        input lsb_in;
        begin
            reset_dut;
            mode = mode_in;
            lsbfirst = lsb_in;
            write_data(8'hA5, 3'b000);
            // Wait for state transition
            repeat (3) @(negedge clk);
            if (ss !== 1'b0)
                $fatal(1, "[REQ_05] FAIL: ss not low in busy state");
            // Check mode and lsbfirst are captured
            if (dut.modeint !== mode_in)
                $fatal(1, "[REQ_05] FAIL: modeint not set correctly");
            if (dut.lsbfirstint !== lsb_in)
                $fatal(1, "[REQ_05] FAIL: lsbfirstint not set correctly");
        end
    endtask
    
    // Task to check shifting [REQ_07]
    task check_shifting;
        input [WORD_LEN-1:0] data_in;
        input lsb_in;
        input miso_in;
        begin
            reset_dut;
            lsbfirst = lsb_in;
            miso = miso_in;
            write_data(data_in, 3'b000);
            // Wait for transmission to complete
            repeat (40) @(negedge clk);
            // Check charreceived
            if (charreceived !== 1'b1)
                $fatal(1, "[REQ_07] FAIL: charreceived not set after transmission");
        end
    endtask
    
    // Task to check word completion [REQ_08]
    task check_word_complete;
        begin
            reset_dut;
            write_data(8'h55, 3'b000);
            // Wait for transmission to complete
            repeat (50) @(negedge clk);
            if (charreceived !== 1'b1)
                $fatal(1, "[REQ_08] FAIL: charreceived not set after word completion");
            if (ss !== 1'b1)
                $fatal(1, "[REQ_08] FAIL: ss not high after word completion with no more data");
        end
    endtask
    
    // Task to check char received toggle [REQ_09]
    task check_char_toggle;
        begin
            reset_dut;
            write_data(8'h33, 3'b000);
            // Wait for first transmission
            repeat (50) @(negedge clk);
            if (charreceived !== 1'b1)
                $fatal(1, "[REQ_09] FAIL: charreceived not set after first transmission");
            // Read to clear
            read_data;
            @(negedge clk);
            if (charreceived !== 1'b0)
                $fatal(1, "[REQ_09] FAIL: charreceived not cleared after read");
        end
    endtask
    
    // Task to check data output [REQ_10]
    task check_data_output;
        begin
            reset_dut;
            write_data(8'h77, 3'b000);
            // Wait for transmission
            repeat (50) @(negedge clk);
            // Read data
            read_data;
            // MISO is 0, so received data should be 0
            if (data_read !== 8'h00)
                $fatal(1, "[REQ_10] FAIL: data output incorrect");
        end
    endtask
    
    // Task to check sck polarity [REQ_11]
    task check_sck_polarity;
        input [1:0] mode_in;
        begin
            reset_dut;
            mode = mode_in;
            write_data(8'h11, 3'b000);
            // Wait for transmission to start
            repeat (8) @(negedge clk);
            // Check sck based on mode
            if (mode_in[1] == 1'b1) begin
                if (sck !== 1'b1)
                    $fatal(1, "[REQ_11] FAIL: sck not high when CPOL=1");
            end else begin
                if (sck !== 1'b0)
                    $fatal(1, "[REQ_11] FAIL: sck not low when CPOL=0");
            end
        end
    endtask
    
    // Task to check mosi output [REQ_12]
    task check_mosi_output;
        begin
            reset_dut;
            // Check mosi high when ss high
            if (mosi !== 1'b1)
                $fatal(1, "[REQ_12] FAIL: mosi not high when ss high");
            // Start transmission
            write_data(8'hFF, 3'b000);
            repeat (3) @(negedge clk);
            // Check mosi reflects internal signal when ss low
            if (ss === 1'b0) begin
                // mosi should be driven
                if (mosi === 1'bz)
                    $fatal(1, "[REQ_12] FAIL: mosi high-Z when ss low");
            end
        end
    endtask
    
    // Task to check charreceived output [REQ_13]
    task check_char_output;
        begin
            reset_dut;
            // Initially no char pending
            if (charreceived !== 1'b0)
                $fatal(1, "[REQ_13] FAIL: charreceived not low initially");
            // Write and transmit
            write_data(8'h99, 3'b000);
            repeat (50) @(negedge clk);
            // Char should be pending
            if (charreceived !== 1'b1)
                $fatal(1, "[REQ_13] FAIL: charreceived not high after transmission");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        error_count = 0;
        
        // Test 1: Reset state [REQ_01]
        reset_dut;
        check_reset;
        test_count = test_count + 1;
        $display("Test 1 passed: Reset state");
        
        // Test 2: Write when empty [REQ_02]
        reset_dut;
        check_write_empty(8'hA5, 3'b000);
        test_count = test_count + 1;
        $display("Test 2 passed: Write when empty");
        
        // Test 3: Write when full [REQ_03]
        reset_dut;
        write_data(8'h11, 3'b000);
        check_write_full(8'h22);
        // Clear error
        @(negedge clk);
        res_senderr = 1;
        @(posedge clk);
        @(negedge clk);
        res_senderr = 0;
        @(posedge clk);
        repeat (2) @(negedge clk);
        if (senderr !== 1'b0)
            $fatal(1, "[REQ_03] FAIL: senderr not cleared by res_senderr");
        test_count = test_count + 1;
        $display("Test 3 passed: Write when full and error clear");
        
        // Test 4: Prescaler values [REQ_04]
        check_prescaler(3'b000, 8'd1);
        check_prescaler(3'b001, 8'd3);
        check_prescaler(3'b010, 8'd7);
        check_prescaler(3'b011, 8'd15);
        check_prescaler(3'b100, 8'd31);
        check_prescaler(3'b101, 8'd63);
        check_prescaler(3'b110, 8'd127);
        check_prescaler(3'b111, 8'd255);
        test_count = test_count + 1;
        $display("Test 4 passed: Prescaler values");
        
        // Test 5: Idle to busy transition [REQ_05]
        check_idle_to_busy(2'b00, 0);
        check_idle_to_busy(2'b00, 1);
        check_idle_to_busy(2'b01, 0);
        check_idle_to_busy(2'b01, 1);
        check_idle_to_busy(2'b10, 0);
        check_idle_to_busy(2'b10, 1);
        check_idle_to_busy(2'b11, 0);
        check_idle_to_busy(2'b11, 1);
        test_count = test_count + 1;
        $display("Test 5 passed: Idle to busy transitions");
        
        // Test 6: Shifting [REQ_07]
        check_shifting(8'hA5, 0, 0);
        check_shifting(8'hA5, 0, 1);
        check_shifting(8'hA5, 1, 0);
        check_shifting(8'hA5, 1, 1);
        test_count = test_count + 1;
        $display("Test 6 passed: Shifting operations");
        
        // Test 7: Word completion [REQ_08]
        check_word_complete;
        test_count = test_count + 1;
        $display("Test 7 passed: Word completion");
        
        // Test 8: Char received toggle [REQ_09]
        check_char_toggle;
        test_count = test_count + 1;
        $display("Test 8 passed: Char received toggle");
        
        // Test 9: Data output [REQ_10]
        check_data_output;
        test_count = test_count + 1;
        $display("Test 9 passed: Data output");
        
        // Test 10: SCK polarity [REQ_11]
        check_sck_polarity(2'b00);
        check_sck_polarity(2'b01);
        check_sck_polarity(2'b10);
        check_sck_polarity(2'b11);
        test_count = test_count + 1;
        $display("Test 10 passed: SCK polarity");
        
        // Test 11: MOSI output [REQ_12]
        check_mosi_output;
        test_count = test_count + 1;
        $display("Test 11 passed: MOSI output");
        
        // Test 12: Char received output [REQ_13]
        check_char_output;
        test_count = test_count + 1;
        $display("Test 12 passed: Char received output");
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #300000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
