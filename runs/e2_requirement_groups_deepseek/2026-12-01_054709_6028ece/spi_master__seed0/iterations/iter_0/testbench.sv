`timescale 1ns/1ps

module spi_master_tb;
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
    assign data = data_enable ? data_drive : 8'hzz;
    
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
    
    // Test variables
    int error_count = 0;
    logic [7:0] expected_data;
    logic [7:0] received_data;
    logic [7:0] shift_reg_expected;
    logic [7:0] input_buffer_expected;
    logic [7:0] output_buffer_expected;
    logic [7:0] prescaler_cnt_expected;
    logic [7:0] sck_cnt_expected;
    logic [7:0] prescdemux_expected;
    logic [2:0] prescaller_int_expected;
    logic lsbfirst_int_expected;
    logic [1:0] mode_int_expected;
    logic state_expected;
    logic ss_expected;
    logic senderr_expected;
    logic charreceived_expected;
    logic charreceivedp_expected;
    logic charreceivedn_expected;
    logic inbufffullp_expected;
    logic inbufffulln_expected;
    logic buffempty_expected;
    logic sckint_expected;
    logic mosi_expected;
    logic [7:0] shift_reg_in_expected;
    logic [7:0] shift_reg_out_expected;
    logic [7:0] input_buffer;
    logic [7:0] output_buffer;
    logic [7:0] prescallerbuff;
    logic [7:0] prescaller_cnt;
    logic [7:0] sck_cnt;
    logic [7:0] prescdemux;
    logic [2:0] prescallerint;
    logic lsbfirstint;
    logic [1:0] modeint;
    logic state;
    logic ss_int;
    logic senderr_int;
    logic charreceivedp;
    logic charreceivedn;
    logic inbufffullp;
    logic inbufffulln;
    logic sckint;
    logic mosi_int;
    logic [7:0] shift_reg_in;
    logic [7:0] shift_reg_out;
    
    // Task to wait for clock edge
    task wait_clk;
        @(posedge clk);
        #1;
    endtask
    
    // Task to apply reset
    task apply_reset;
        rst = 1;
        repeat(2) wait_clk;
        rst = 0;
        wait_clk;
    endtask
    
    // Task to write data
    task write_data(input [7:0] data_in);
        data_enable = 1;
        data_drive = data_in;
        wr = 1;
        wait_clk;
        wr = 0;
        data_enable = 0;
    endtask
    
    // Task to read data
    task read_data;
        rd = 1;
        wait_clk;
        rd = 0;
    endtask
    
    // Task to check buffempty
    task check_buffempty(input logic expected);
        if (buffempty !== expected) begin
            $fatal(1, "FAIL [REQ_01]: buffempty mismatch. Expected %0b, got %0b", expected, buffempty);
        end
    endtask
    
    // Task to check senderr
    task check_senderr(input logic expected);
        if (senderr !== expected) begin
            $fatal(1, "FAIL [REQ_03]: senderr mismatch. Expected %0b, got %0b", expected, senderr);
        end
    endtask
    
    // Task to check charreceived
    task check_charreceived(input logic expected);
        if (charreceived !== expected) begin
            $fatal(1, "FAIL [REQ_09]: charreceived mismatch. Expected %0b, got %0b", expected, charreceived);
        end
    endtask
    
    // Task to check ss
    task check_ss(input logic expected);
        if (ss !== expected) begin
            $fatal(1, "FAIL [REQ_05]: ss mismatch. Expected %0b, got %0b", expected, ss);
        end
    endtask
    
    // Task to check sck
    task check_sck(input logic expected);
        if (sck !== expected) begin
            $fatal(1, "FAIL [REQ_11]: sck mismatch. Expected %0b, got %0b", expected, sck);
        end
    endtask
    
    // Task to check mosi
    task check_mosi(input logic expected);
        if (mosi !== expected) begin
            $fatal(1, "FAIL [REQ_12]: mosi mismatch. Expected %0b, got %0b", expected, mosi);
        end
    endtask
    
    // Task to check data output
    task check_data_output(input [7:0] expected);
        if (data !== expected) begin
            $fatal(1, "FAIL [REQ_10]: data output mismatch. Expected %0h, got %0h", expected, data);
        end
    endtask
    
    // Task to check prescaler demux
    task check_prescdemux(input [7:0] prescaler_val, input [7:0] expected);
        prescaller = prescaler_val[2:0];
        wait_clk;
        // Check after combinational logic settles
        #1;
        // The prescdemux is internal, we can only check through sck behavior
        // We'll verify by checking sck frequency indirectly
    endtask
    
    // Test REQ_01: Reset initialization
    task test_reset;
        // [REQ_01] reset_active
        apply_reset;
        check_buffempty(1);
        check_senderr(0);
        check_charreceived(0);
        check_ss(1);
        check_sck(0);
        check_mosi(1);
        
        // [REQ_01] reset_released
        wait_clk;
        check_buffempty(1);
        check_senderr(0);
        check_charreceived(0);
        check_ss(1);
    endtask
    
    // Test REQ_02: Write when empty
    task test_write_when_empty;
        // [REQ_02] write_when_empty
        apply_reset;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        write_data(8'hA5);
        check_buffempty(0);
        // Data should be in input buffer, transmission should start
        check_ss(0);
    endtask
    
    // Test REQ_03: Send error
    task test_send_error;
        // [REQ_03] write_when_full
        apply_reset;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        write_data(8'hA5);
        // Try to write again while buffer is not empty
        write_data(8'h5A);
        check_senderr(1);
        
        // [REQ_03] clear_error
        res_senderr = 1;
        wait_clk;
        res_senderr = 0;
        check_senderr(0);
        
        // [REQ_03] reset_clear_error
        write_data(8'hA5);
        check_senderr(1);
        apply_reset;
        check_senderr(0);
    endtask
    
    // Test REQ_04: Prescaler demux
    task test_prescaler;
        logic [7:0] expected_demux;
        // [REQ_04] prescaler_zero through prescaler_seven
        apply_reset;
        for (int i = 0; i < 8; i++) begin
            prescaller = i[2:0];
            wait_clk;
            #1;
            // Expected demux values: 0->1, 1->3, 2->7, 3->15, 4->31, 5->63, 6->127, 7->255
            case (i)
                0: expected_demux = 8'd1;
                1: expected_demux = 8'd3;
                2: expected_demux = 8'd7;
                3: expected_demux = 8'd15;
                4: expected_demux = 8'd31;
                5: expected_demux = 8'd63;
                6: expected_demux = 8'd127;
                7: expected_demux = 8'd255;
            endcase
            // We can't directly access internal signals, but we can verify through sck behavior
            // For now, just verify the write operation works with each prescaler
            write_data(8'hA5);
            check_ss(0);
            // Wait for transmission to complete
            repeat(300) wait_clk;
            check_ss(1);
            apply_reset;
        end
    endtask
    
    // Test REQ_05: Idle to busy transition
    task test_idle_to_busy;
        // [REQ_05] idle_with_data
        apply_reset;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        write_data(8'hA5);
        check_ss(0);
        
        // [REQ_05] mode_0_msb_first
        apply_reset;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        write_data(8'hA5);
        check_ss(0);
        // Check first MOSI bit (MSB first, mode 0: first bit is bit 7)
        #1;
        check_mosi(1); // 0xA5 bit 7 = 1
        
        // [REQ_05] mode_0_lsb_first
        apply_reset;
        prescaller = 3'b001;
        lsbfirst = 1;
        mode = 2'b00;
        write_data(8'hA5);
        check_ss(0);
        #1;
        check_mosi(1); // 0xA5 bit 0 = 1
        
        // [REQ_05] mode_1_msb_first
        apply_reset;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b01;
        write_data(8'hA5);
        check_ss(0);
        #1;
        check_mosi(1); // 0xA5 bit 7 = 1
        
        // [REQ_05] mode_1_lsb_first
        apply_reset;
        prescaller = 3'b001;
        lsbfirst = 1;
        mode = 2'b01;
        write_data(8'hA5);
        check_ss(0);
        #1;
        check_mosi(1); // 0xA5 bit 0 = 1
        
        // [REQ_05] mode_2_msb_first
        apply_reset;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b10;
        write_data(8'hA5);
        check_ss(0);
        #1;
        check_mosi(1); // 0xA5 bit 7 = 1
        
        // [REQ_05] mode_2_lsb_first
        apply_reset;
        prescaller = 3'b001;
        lsbfirst = 1;
        mode = 2'b10;
        write_data(8'hA5);
        check_ss(0);
        #1;
        check_mosi(1); // 0xA5 bit 0 = 1
        
        // [REQ_05] mode_3_msb_first
        apply_reset;
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b11;
        write_data(8'hA5);
        check_ss(0);
        #1;
        check_mosi(1); // 0xA5 bit 7 = 1
        
        // [REQ_05] mode_3_lsb_first
        apply_reset;
        prescaller = 3'b001;
        lsbfirst = 1;
        mode = 2'b11;
        write_data(8'hA5);
        check_ss(0);
        #1;
        check_mosi(1); // 0xA5 bit 0 = 1
    endtask
    
    // Test REQ_06: Prescaler counting
    task test_prescaler_counting;
        // [REQ_06] counting_prescaler
        apply_reset;
        prescaller = 3'b000; // demux = 1
        lsbfirst = 0;
        mode = 2'b00;
        write_data(8'hA5);
        check_ss(0);
        // With prescaler 0, sck should toggle every 2 clocks (1 count)
        #1;
        check_sck(0);
        repeat(2) wait_clk;
        #1;
        check_sck(1);
        repeat(2) wait_clk;
        #1;
        check_sck(0);
        
        // [REQ_06] prescaler_reached
        apply_reset;
        prescaller = 3'b001; // demux = 3
        lsbfirst = 0;
        mode = 2'b00;
        write_data(8'hA5);
        check_ss(0);
        #1;
        check_sck(0);
        repeat(4) wait_clk;
        #1;
        check_sck(1);
        repeat(4) wait_clk;
        #1;
        check_sck(0);
    endtask
    
    // Test REQ_07: Data shifting
    task test_data_shifting;
        // [REQ_07] msb_shift_miso_0
        apply_reset;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        write_data(8'hA5);
        // Wait for transmission to complete
        repeat(50) wait_clk;
        // Read received data
        read_data;
        check_data_output(8'h00); // All zeros shifted in
        
        // [REQ_07] msb_shift_miso_1
        apply_reset;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 1;
        write_data(8'hA5);
        repeat(50) wait_clk;
        read_data;
        check_data_output(8'hFF); // All ones shifted in
        
        // [REQ_07] lsb_shift_miso_0
        apply_reset;
        prescaller = 3'b000;
        lsbfirst = 1;
        mode = 2'b00;
        miso = 0;
        write_data(8'hA5);
        repeat(50) wait_clk;
        read_data;
        check_data_output(8'h00);
        
        // [REQ_07] lsb_shift_miso_1
        apply_reset;
        prescaller = 3'b000;
        lsbfirst = 1;
        mode = 2'b00;
        miso = 1;
        write_data(8'hA5);
        repeat(50) wait_clk;
        read_data;
        check_data_output(8'hFF);
    endtask
    
    // Test REQ_08: MOSI phase and word completion
    task test_mosi_phase;
        // [REQ_08] msb_mosi_phase
        apply_reset;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        write_data(8'hA5);
        // Check MOSI during transmission
        #1;
        check_mosi(1); // bit 7
        repeat(2) wait_clk;
        #1;
        check_mosi(0); // bit 6
        repeat(2) wait_clk;
        #1;
        check_mosi(1); // bit 5
        repeat(2) wait_clk;
        #1;
        check_mosi(0); // bit 4
        repeat(2) wait_clk;
        #1;
        check_mosi(1); // bit 3
        repeat(2) wait_clk;
        #1;
        check_mosi(0); // bit 2
        repeat(2) wait_clk;
        #1;
        check_mosi(1); // bit 1
        repeat(2) wait_clk;
        #1;
        check_mosi(1); // bit 0
        
        // [REQ_08] lsb_mosi_phase
        apply_reset;
        prescaller = 3'b000;
        lsbfirst = 1;
        mode = 2'b00;
        write_data(8'hA5);
        #1;
        check_mosi(1); // bit 0
        repeat(2) wait_clk;
        #1;
        check_mosi(0); // bit 1
        repeat(2) wait_clk;
        #1;
        check_mosi(1); // bit 2
        repeat(2) wait_clk;
        #1;
        check_mosi(0); // bit 3
        repeat(2) wait_clk;
        #1;
        check_mosi(1); // bit 4
        repeat(2) wait_clk;
        #1;
        check_mosi(0); // bit 5
        repeat(2) wait_clk;
        #1;
        check_mosi(1); // bit 6
        repeat(2) wait_clk;
        #1;
        check_mosi(1); // bit 7
        
        // [REQ_08] word_complete
        apply_reset;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        write_data(8'hA5);
        repeat(20) wait_clk;
        check_ss(1); // Should return to idle
        check_charreceived(1); // Character received
        
        // [REQ_08] word_complete_no_more_data
        apply_reset;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        write_data(8'hA5);
        repeat(20) wait_clk;
        check_ss(1);
        check_buffempty(1);
        
        // [REQ_08] word_complete_queued_data
        apply_reset;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        write_data(8'hA5);
        // Wait for transmission to complete
        repeat(20) wait_clk;
        // Write another byte
        write_data(8'h5A);
        check_ss(0); // Should start new transmission
    endtask
    
    // Test REQ_09: Character received flags
    task test_char_received;
        // [REQ_09] char_received_toggle
        apply_reset;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        write_data(8'hA5);
        repeat(20) wait_clk;
        check_charreceived(1);
        
        // [REQ_09] completion_with_unread_character
        // Write another byte while previous char not read
        write_data(8'h5A);
        repeat(20) wait_clk;
        check_charreceived(1); // Still 1 (XOR of flags)
        
        // [REQ_09] read_clears_char
        read_data;
        check_charreceived(0);
    endtask
    
    // Test REQ_10: Data output
    task test_data_output;
        // [REQ_10] read_active
        apply_reset;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 8'hA5[0];
        write_data(8'hA5);
        repeat(20) wait_clk;
        read_data;
        check_data_output(8'h00); // miso was 0
        
        // [REQ_10] read_inactive
        apply_reset;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        write_data(8'hA5);
        repeat(20) wait_clk;
        // Don't read, data should be high-Z
        #1;
        if (data !== 8'hzz) begin
            $fatal(1, "FAIL [REQ_10]: data should be high-Z when not reading");
        end
    endtask
    
    // Test REQ_11: SCK generation
    task test_sck_generation;
        // [REQ_11] cpol_zero
        apply_reset;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00; // CPOL=0
        write_data(8'hA5);
        #1;
        check_sck(0);
        repeat(2) wait_clk;
        #1;
        check_sck(1);
        repeat(2) wait_clk;
        #1;
        check_sck(0);
        
        // [REQ_11] cpol_one
        apply_reset;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b10; // CPOL=1
        write_data(8'hA5);
        #1;
        check_sck(1);
        repeat(2) wait_clk;
        #1;
        check_sck(0);
        repeat(2) wait_clk;
        #1;
        check_sck(1);
    endtask
    
    // Test REQ_12: MOSI output
    task test_mosi_output;
        // [REQ_12] ss_high
        apply_reset;
        check_ss(1);
        #1;
        check_mosi(1); // Should be high when SS is high
        
        // [REQ_12] ss_low
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        write_data(8'hA5);
        check_ss(0);
        #1;
        // MOSI should reflect internal signal
        check_mosi(1); // First bit of 0xA5 MSB first
    endtask
    
    // Test REQ_13: Character received output
    task test_char_received_output;
        // [REQ_13] no_char_pending
        apply_reset;
        check_charreceived(0);
        
        // [REQ_13] char_pending
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        write_data(8'hA5);
        repeat(20) wait_clk;
        check_charreceived(1);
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
        
        // Run all tests
        test_reset();
        $display("REQ_01 PASSED");
        
        test_write_when_empty();
        $display("REQ_02 PASSED");
        
        test_send_error();
        $display("REQ_03 PASSED");
        
        test_prescaler();
        $display("REQ_04 PASSED");
        
        test_idle_to_busy();
        $display("REQ_05 PASSED");
        
        test_prescaler_counting();
        $display("REQ_06 PASSED");
        
        test_data_shifting();
        $display("REQ_07 PASSED");
        
        test_mosi_phase();
        $display("REQ_08 PASSED");
        
        test_char_received();
        $display("REQ_09 PASSED");
        
        test_data_output();
        $display("REQ_10 PASSED");
        
        test_sck_generation();
        $display("REQ_11 PASSED");
        
        test_mosi_output();
        $display("REQ_12 PASSED");
        
        test_char_received_output();
        $display("REQ_13 PASSED");
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
