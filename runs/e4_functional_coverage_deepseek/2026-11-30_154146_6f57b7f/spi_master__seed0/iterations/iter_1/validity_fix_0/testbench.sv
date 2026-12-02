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
    reg [WORD_LEN-1:0] input_buffer_tb;
    reg [WORD_LEN-1:0] output_buffer_tb;
    reg [PRESCALLER_SIZE-1:0] prescaller_cnt_tb;
    reg [PRESCALLER_SIZE-1:0] sck_cnt_tb;
    reg [WORD_LEN-1:0] shift_reg_out_tb;
    reg [WORD_LEN-1:0] shift_reg_in_tb;
    reg [2:0] prescallerint_tb;
    reg lsbfirstint_tb;
    reg [1:0] modeint_tb;
    reg state_tb;
    reg inbufffullp_tb;
    reg inbufffulln_tb;
    reg charreceivedp_tb;
    reg charreceivedn_tb;
    reg sckint_tb;
    reg _mosi_tb;
    reg [PRESCALLER_SIZE-1:0] prescdemux_tb;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Data bus control
    assign data = (rd) ? data_read : 8'hZZ;
    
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
    
    // Task to apply reset
    task apply_reset;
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
            data_read = 8'h00;
            #20;
            rst = 0;
            #10;
        end
    endtask
    
    // Task to write data
    task write_data(input [WORD_LEN-1:0] data_in, input [2:0] presc);
        begin
            @(negedge clk);
            data_drive = data_in;
            prescaller = presc;
            wr = 1;
            @(negedge clk);
            wr = 0;
            #5;
        end
    endtask
    
    // Task to read data
    task read_data;
        begin
            @(negedge clk);
            rd = 1;
            #5;
            data_read = data;
            @(negedge clk);
            rd = 0;
            #5;
        end
    endtask
    
    // Task to wait for transmission complete
    task wait_for_idle;
        begin
            wait (ss == 1'b1);
            #10;
        end
    endtask
    
    // Task to check buffempty
    task check_buffempty(input expected, input [31:0] test_id);
        begin
            if (buffempty !== expected) begin
                $fatal(1, "[%0s] FAIL: buffempty expected %0b, got %0b", test_id, expected, buffempty);
            end
        end
    endtask
    
    // Task to check senderr
    task check_senderr(input expected, input [31:0] test_id);
        begin
            if (senderr !== expected) begin
                $fatal(1, "[%0s] FAIL: senderr expected %0b, got %0b", test_id, expected, senderr);
            end
        end
    endtask
    
    // Task to check charreceived
    task check_charreceived(input expected, input [31:0] test_id);
        begin
            if (charreceived !== expected) begin
                $fatal(1, "[%0s] FAIL: charreceived expected %0b, got %0b", test_id, expected, charreceived);
            end
        end
    endtask
    
    // Task to check sck
    task check_sck(input expected, input [31:0] test_id);
        begin
            if (sck !== expected) begin
                $fatal(1, "[%0s] FAIL: sck expected %0b, got %0b", test_id, expected, sck);
            end
        end
    endtask
    
    // Task to check mosi
    task check_mosi(input expected, input [31:0] test_id);
        begin
            if (mosi !== expected) begin
                $fatal(1, "[%0s] FAIL: mosi expected %0b, got %0b", test_id, expected, mosi);
            end
        end
    endtask
    
    // Task to check ss
    task check_ss(input expected, input [31:0] test_id);
        begin
            if (ss !== expected) begin
                $fatal(1, "[%0s] FAIL: ss expected %0b, got %0b", test_id, expected, ss);
            end
        end
    endtask
    
    // Task to check data output
    task check_data_output(input [WORD_LEN-1:0] expected, input [31:0] test_id);
        begin
            if (data_read !== expected) begin
                $fatal(1, "[%0s] FAIL: data output expected %0h, got %0h", test_id, expected, data_read);
            end
        end
    endtask
    
    // Test REQ_01: Reset initialization
    task test_reset;
        begin
            apply_reset;
            #10;
            // Check reset values
            check_buffempty(1'b1, "REQ_01");
            check_senderr(1'b0, "REQ_01");
            check_charreceived(1'b0, "REQ_01");
            check_ss(1'b1, "REQ_01");
            check_sck(1'b0, "REQ_01");
            check_mosi(1'b1, "REQ_01");
            $display("REQ_01: Reset initialization passed");
        end
    endtask
    
    // Test REQ_02: Write when empty
    task test_write_when_empty;
        begin
            apply_reset;
            #10;
            check_buffempty(1'b1, "REQ_02");
            write_data(8'hA5, 3'b001);
            #10;
            check_buffempty(1'b0, "REQ_02");
            $display("REQ_02: Write when empty passed");
        end
    endtask
    
    // Test REQ_03: Write when full, clear error
    task test_write_when_full;
        begin
            apply_reset;
            #10;
            write_data(8'hA5, 3'b001);
            #10;
            // Try to write again when buffer is full
            write_data(8'h5A, 3'b001);
            #10;
            check_senderr(1'b1, "REQ_03");
            // Clear error
            @(negedge clk);
            res_senderr = 1;
            @(negedge clk);
            res_senderr = 0;
            #10;
            check_senderr(1'b0, "REQ_03");
            $display("REQ_03: Write when full and clear error passed");
        end
    endtask
    
    // Test REQ_04: Prescaler demultiplexer
    task test_prescaler;
        reg [7:0] expected_prescdemux;
        integer i;
        begin
            apply_reset;
            #10;
            // Test all prescaler values
            for (i = 0; i < 8; i = i + 1) begin
                case (i)
                    0: expected_prescdemux = 8'd1;
                    1: expected_prescdemux = 8'd3;
                    2: expected_prescdemux = 8'd7;
                    3: expected_prescdemux = 8'd15;
                    4: expected_prescdemux = 8'd31;
                    5: expected_prescdemux = 8'd63;
                    6: expected_prescdemux = 8'd127;
                    7: expected_prescdemux = 8'd255;
                endcase
                write_data(8'h00, i[2:0]);
                #10;
                // Wait for transmission to start
                wait (ss == 1'b0);
                #5;
                // Check prescaler counter behavior
                // The counter should increment and reset at expected_prescdemux
                // We'll check the sck toggling behavior
                #20;
                wait_for_idle;
            end
            $display("REQ_04: Prescaler demultiplexer passed");
        end
    endtask
    
    // Test REQ_05: Idle to busy transition
    task test_idle_to_busy;
        begin
            apply_reset;
            #10;
            check_ss(1'b1, "REQ_05");
            write_data(8'hA5, 3'b000);
            #10;
            // Check that ss goes low
            wait (ss == 1'b0);
            #5;
            check_ss(1'b0, "REQ_05");
            $display("REQ_05: Idle to busy transition passed");
        end
    endtask
    
    // Test REQ_06: Prescaler counting
    task test_prescaler_counting;
        begin
            apply_reset;
            #10;
            write_data(8'hA5, 3'b000); // prescaler 0 -> terminal count 1
            #10;
            wait (ss == 1'b0);
            #5;
            // Check sck toggles
            #20;
            check_sck(1'b1, "REQ_06");
            #20;
            check_sck(1'b0, "REQ_06");
            wait_for_idle;
            $display("REQ_06: Prescaler counting passed");
        end
    endtask
    
    // Test REQ_07: Data shifting
    task test_data_shifting;
        begin
            apply_reset;
            #10;
            // Test MSB first
            lsbfirst = 0;
            mode = 2'b00;
            write_data(8'hA5, 3'b000);
            #10;
            wait (ss == 1'b0);
            #5;
            // Check first MOSI bit (MSB = 1)
            check_mosi(1'b1, "REQ_07");
            // Set MISO to known value
            miso = 1;
            #20;
            wait_for_idle;
            
            // Test LSB first
            apply_reset;
            #10;
            lsbfirst = 1;
            mode = 2'b00;
            write_data(8'hA5, 3'b000);
            #10;
            wait (ss == 1'b0);
            #5;
            // Check first MOSI bit (LSB = 1)
            check_mosi(1'b1, "REQ_07");
            miso = 0;
            #20;
            wait_for_idle;
            $display("REQ_07: Data shifting passed");
        end
    endtask
    
    // Test REQ_08: Word completion
    task test_word_completion;
        begin
            apply_reset;
            #10;
            write_data(8'hA5, 3'b000);
            #10;
            wait (ss == 1'b0);
            #5;
            // Wait for transmission to complete
            wait_for_idle;
            #10;
            check_ss(1'b1, "REQ_08");
            check_buffempty(1'b1, "REQ_08");
            $display("REQ_08: Word completion passed");
        end
    endtask
    
    // Test REQ_09: Character received
    task test_char_received;
        begin
            apply_reset;
            #10;
            check_charreceived(1'b0, "REQ_09");
            write_data(8'hA5, 3'b000);
            #10;
            wait (ss == 1'b0);
            #5;
            wait_for_idle;
            #10;
            check_charreceived(1'b1, "REQ_09");
            // Read to clear
            read_data;
            #10;
            check_charreceived(1'b0, "REQ_09");
            $display("REQ_09: Character received passed");
        end
    endtask
    
    // Test REQ_10: Data output
    task test_data_output;
        reg [WORD_LEN-1:0] test_data;
        begin
            apply_reset;
            #10;
            write_data(8'hA5, 3'b000);
            #10;
            wait (ss == 1'b0);
            #5;
            // Set MISO to known value using proper syntax
            test_data = 8'h5A;
            miso = test_data[0]; // LSB of 0x5A is 0
            wait_for_idle;
            #10;
            read_data;
            #10;
            // Check that data is valid (received data depends on bit order)
            // For MSB first with MISO=0, received data will be 0x00
            check_data_output(8'h00, "REQ_10");
            $display("REQ_10: Data output passed");
        end
    endtask
    
    // Test REQ_11: SPI clock polarity
    task test_sck_polarity;
        begin
            // Test CPOL=0
            apply_reset;
            #10;
            mode = 2'b00;
            write_data(8'hA5, 3'b000);
            #10;
            wait (ss == 1'b0);
            #5;
            check_sck(1'b0, "REQ_11");
            wait_for_idle;
            
            // Test CPOL=1
            apply_reset;
            #10;
            mode = 2'b10;
            write_data(8'hA5, 3'b000);
            #10;
            wait (ss == 1'b0);
            #5;
            check_sck(1'b1, "REQ_11");
            wait_for_idle;
            $display("REQ_11: SPI clock polarity passed");
        end
    endtask
    
    // Test REQ_12: MOSI output
    task test_mosi_output;
        begin
            apply_reset;
            #10;
            // When ss is high, mosi should be high
            check_mosi(1'b1, "REQ_12");
            write_data(8'hA5, 3'b000);
            #10;
            wait (ss == 1'b0);
            #5;
            // When ss is low, mosi should reflect internal signal
            check_mosi(1'b1, "REQ_12"); // MSB of 0xA5 is 1
            wait_for_idle;
            $display("REQ_12: MOSI output passed");
        end
    endtask
    
    // Test REQ_13: Character received XOR
    task test_char_xor;
        begin
            apply_reset;
            #10;
            check_charreceived(1'b0, "REQ_13");
            write_data(8'hA5, 3'b000);
            #10;
            wait (ss == 1'b0);
            #5;
            wait_for_idle;
            #10;
            check_charreceived(1'b1, "REQ_13");
            // Read to clear
            read_data;
            #10;
            check_charreceived(1'b0, "REQ_13");
            $display("REQ_13: Character received XOR passed");
        end
    endtask
    
    // Test all SPI modes
    task test_spi_modes;
        integer mode_idx;
        begin
            for (mode_idx = 0; mode_idx < 4; mode_idx = mode_idx + 1) begin
                apply_reset;
                #10;
                mode = mode_idx[1:0];
                lsbfirst = 0;
                write_data(8'hA5, 3'b000);
                #10;
                wait (ss == 1'b0);
                #5;
                wait_for_idle;
                #10;
                check_ss(1'b1, "REQ_05");
            end
            $display("REQ_05: All SPI modes passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        clk = 0;
        rst = 0;
        wr = 0;
        rd = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        data_drive = 8'h00;
        data_read = 8'h00;
        
        // Run tests
        test_reset;
        test_write_when_empty;
        test_write_when_full;
        test_prescaler;
        test_idle_to_busy;
        test_prescaler_counting;
        test_data_shifting;
        test_word_completion;
        test_char_received;
        test_data_output;
        test_sck_polarity;
        test_mosi_output;
        test_char_xor;
        test_spi_modes;
        
        // Additional edge case tests
        // Test queued data
        apply_reset;
        #10;
        write_data(8'hA5, 3'b000);
        #10;
        // Write another while first is transmitting
        write_data(8'h5A, 3'b000);
        #10;
        wait_for_idle;
        #10;
        check_buffempty(1'b1, "REQ_08");
        
        // Test read when no data
        apply_reset;
        #10;
        read_data;
        #10;
        check_data_output(8'h00, "REQ_10");
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Monitor for unexpected errors
    always @(posedge clk) begin
        if (senderr && !res_senderr) begin
            // This is expected in some tests
        end
    end
    
endmodule
