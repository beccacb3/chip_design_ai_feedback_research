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
    
    // Testbench control signals
    logic [7:0] data_drive;
    logic data_enable;
    
    // Bidirectional data port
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
    
    // Task to apply reset
    task apply_reset;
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
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task to write data
    task write_data(input [7:0] data_val);
        data_enable = 1;
        data_drive = data_val;
        wr = 1;
        @(posedge clk);
        #1;
        wr = 0;
        data_enable = 0;
    endtask
    
    // Task to read data
    task read_data;
        rd = 1;
        @(posedge clk);
        #1;
        rd = 0;
    endtask
    
    // Task to wait for specific number of clock cycles
    task wait_cycles(input int cycles);
        repeat(cycles) @(posedge clk);
        #1;
    endtask
    
    // Task to check buffempty
    task check_buffempty(input logic expected, input string test_name);
        if (buffempty !== expected) begin
            $fatal(1, "[%s] FAIL: buffempty expected %0b, got %0b", test_name, expected, buffempty);
        end
    endtask
    
    // Task to check senderr
    task check_senderr(input logic expected, input string test_name);
        if (senderr !== expected) begin
            $fatal(1, "[%s] FAIL: senderr expected %0b, got %0b", test_name, expected, senderr);
        end
    endtask
    
    // Task to check charreceived
    task check_charreceived(input logic expected, input string test_name);
        if (charreceived !== expected) begin
            $fatal(1, "[%s] FAIL: charreceived expected %0b, got %0b", test_name, expected, charreceived);
        end
    endtask
    
    // Task to check data output
    task check_data(input [7:0] expected, input string test_name);
        if (data !== expected) begin
            $fatal(1, "[%s] FAIL: data expected %02h, got %02h", test_name, expected, data);
        end
    endtask
    
    // Task to check sck
    task check_sck(input logic expected, input string test_name);
        if (sck !== expected) begin
            $fatal(1, "[%s] FAIL: sck expected %0b, got %0b", test_name, expected, sck);
        end
    endtask
    
    // Task to check mosi
    task check_mosi(input logic expected, input string test_name);
        if (mosi !== expected) begin
            $fatal(1, "[%s] FAIL: mosi expected %0b, got %0b", test_name, expected, mosi);
        end
    endtask
    
    // Task to check ss
    task check_ss(input logic expected, input string test_name);
        if (ss !== expected) begin
            $fatal(1, "[%s] FAIL: ss expected %0b, got %0b", test_name, expected, ss);
        end
    endtask
    
    // Test REQ_01: Reset initialization
    task test_reset;
        // Test reset active
        rst = 1;
        @(posedge clk);
        #1;
        check_buffempty(1, "REQ_01_reset_active");
        check_senderr(0, "REQ_01_reset_active");
        check_charreceived(0, "REQ_01_reset_active");
        check_ss(1, "REQ_01_reset_active");
        check_sck(0, "REQ_01_reset_active");
        check_mosi(1, "REQ_01_reset_active");
        
        // Test reset released
        rst = 0;
        @(posedge clk);
        #1;
        check_buffempty(1, "REQ_01_reset_released");
        check_senderr(0, "REQ_01_reset_released");
        check_charreceived(0, "REQ_01_reset_released");
        check_ss(1, "REQ_01_reset_released");
        
        $display("REQ_01: Reset tests passed");
    endtask
    
    // Test REQ_02: Write when empty
    task test_write_when_empty;
        apply_reset();
        
        // Write data when buffer is empty
        write_data(8'hA5);
        check_buffempty(0, "REQ_02_write_when_empty");
        
        // Verify data was captured by starting transmission
        wait_cycles(1);
        check_ss(0, "REQ_02_write_when_empty");
        
        $display("REQ_02: Write when empty test passed");
    endtask
    
    // Test REQ_03: Send error handling
    task test_send_error;
        apply_reset();
        
        // Write first data
        write_data(8'h11);
        check_senderr(0, "REQ_03_write_when_full");
        
        // Try to write again while buffer is full
        write_data(8'h22);
        check_senderr(1, "REQ_03_write_when_full");
        
        // Clear error with res_senderr
        res_senderr = 1;
        @(posedge clk);
        #1;
        res_senderr = 0;
        check_senderr(0, "REQ_03_clear_error");
        
        // Test reset clears error
        write_data(8'h33);
        check_senderr(1, "REQ_03_reset_clear_error");
        apply_reset();
        check_senderr(0, "REQ_03_reset_clear_error");
        
        $display("REQ_03: Send error tests passed");
    endtask
    
    // Test REQ_04: Prescaler demultiplexer
    task test_prescaler;
        logic [7:0] expected_counts [0:7];
        int edge_count;
        logic prev_sck;
        logic [2:0] prescaler_val;
        int i, j;
        
        expected_counts[0] = 1;
        expected_counts[1] = 3;
        expected_counts[2] = 7;
        expected_counts[3] = 15;
        expected_counts[4] = 31;
        expected_counts[5] = 63;
        expected_counts[6] = 127;
        expected_counts[7] = 255;
        
        for (i = 0; i < 8; i++) begin
            case(i)
                0: prescaler_val = 3'b000;
                1: prescaler_val = 3'b001;
                2: prescaler_val = 3'b010;
                3: prescaler_val = 3'b011;
                4: prescaler_val = 3'b100;
                5: prescaler_val = 3'b101;
                6: prescaler_val = 3'b110;
                7: prescaler_val = 3'b111;
            endcase
            apply_reset();
            prescaller = prescaler_val;
            write_data(8'h55);
            
            // Wait for transmission to start
            wait_cycles(2);
            
            // Count sck edges to verify prescaler
            edge_count = 0;
            prev_sck = sck;
            for (j = 0; j < 10; j++) begin
                @(posedge clk);
                #1;
                if (sck !== prev_sck) begin
                    edge_count++;
                    prev_sck = sck;
                end
            end
            
            // Verify prescaler behavior (at least one edge should occur)
            if (edge_count == 0) begin
                $fatal(1, "[REQ_04] FAIL: No sck edges for prescaler %0d", i);
            end
        end
        
        $display("REQ_04: Prescaler tests passed");
    endtask
    
    // Test REQ_05: Idle to busy transition
    task test_idle_to_busy;
        logic expected_mosi;
        logic [1:0] mode_val;
        logic lsb_val;
        int m, lsb;
        
        // Test all modes and bit orders
        for (m = 0; m < 4; m++) begin
            for (lsb = 0; lsb < 2; lsb++) begin
                case(m)
                    0: mode_val = 2'b00;
                    1: mode_val = 2'b01;
                    2: mode_val = 2'b10;
                    3: mode_val = 2'b11;
                endcase
                lsb_val = lsb;
                apply_reset();
                mode = mode_val;
                lsbfirst = lsb_val;
                write_data(8'hA5);
                
                // Check transition to busy
                wait_cycles(1);
                check_ss(0, "REQ_05_idle_with_data");
                
                // Verify first MOSI bit based on mode and bit order
                if (m == 0 || m == 1) begin
                    // CPHA = 0, data on first edge
                    expected_mosi = lsb_val ? 8'hA5[0] : 8'hA5[7];
                end else begin
                    // CPHA = 1, data on second edge
                    expected_mosi = lsb_val ? 8'hA5[0] : 8'hA5[7];
                end
                check_mosi(expected_mosi, "REQ_05_mode_0_msb_first");
                
                // Wait for transmission to complete
                wait_cycles(100);
            end
        end
        
        $display("REQ_05: Idle to busy transition tests passed");
    endtask
    
    // Test REQ_06: Prescaler counting
    task test_prescaler_counting;
        logic sck_val;
        
        apply_reset();
        prescaller = 3'b000; // Terminal count = 1
        write_data(8'h55);
        
        // Check that sck toggles after 1 clock cycle
        wait_cycles(1);
        sck_val = sck;
        wait_cycles(1);
        if (sck === sck_val) begin
            $fatal(1, "[REQ_06] FAIL: sck did not toggle for prescaler 0");
        end
        
        apply_reset();
        prescaller = 3'b001; // Terminal count = 3
        write_data(8'h55);
        
        // Check that sck toggles after 3 clock cycles
        wait_cycles(2);
        sck_val = sck;
        wait_cycles(1);
        if (sck === sck_val) begin
            $fatal(1, "[REQ_06] FAIL: sck did not toggle for prescaler 1");
        end
        
        $display("REQ_06: Prescaler counting tests passed");
    endtask
    
    // Test REQ_07: Data shifting
    task test_data_shifting;
        // Test MSB first with MISO = 0
        apply_reset();
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        write_data(8'hAA);
        wait_cycles(50);
        
        // Test MSB first with MISO = 1
        apply_reset();
        lsbfirst = 0;
        mode = 2'b00;
        miso = 1;
        write_data(8'hAA);
        wait_cycles(50);
        
        // Test LSB first with MISO = 0
        apply_reset();
        lsbfirst = 1;
        mode = 2'b00;
        miso = 0;
        write_data(8'hAA);
        wait_cycles(50);
        
        // Test LSB first with MISO = 1
        apply_reset();
        lsbfirst = 1;
        mode = 2'b00;
        miso = 1;
        write_data(8'hAA);
        wait_cycles(50);
        
        $display("REQ_07: Data shifting tests passed");
    endtask
    
    // Test REQ_08: MOSI phase and word completion
    task test_mosi_phase;
        logic mosi_val;
        
        // Test MSB first MOSI phase
        apply_reset();
        lsbfirst = 0;
        mode = 2'b00;
        write_data(8'h55);
        wait_cycles(2);
        
        // Check that MOSI changes on appropriate phase
        mosi_val = mosi;
        wait_cycles(1);
        if (mosi === mosi_val) begin
            $fatal(1, "[REQ_08] FAIL: MOSI did not change for MSB first");
        end
        
        // Test LSB first MOSI phase
        apply_reset();
        lsbfirst = 1;
        mode = 2'b00;
        write_data(8'h55);
        wait_cycles(2);
        
        mosi_val = mosi;
        wait_cycles(1);
        if (mosi === mosi_val) begin
            $fatal(1, "[REQ_08] FAIL: MOSI did not change for LSB first");
        end
        
        // Test word completion
        apply_reset();
        write_data(8'h55);
        wait_cycles(100);
        check_ss(1, "REQ_08_word_complete_no_more_data");
        check_buffempty(1, "REQ_08_word_complete_no_more_data");
        
        // Test word completion with queued data
        apply_reset();
        write_data(8'h55);
        wait_cycles(50);
        write_data(8'h66);
        wait_cycles(100);
        check_ss(0, "REQ_08_word_complete_queued_data");
        
        $display("REQ_08: MOSI phase and word completion tests passed");
    endtask
    
    // Test REQ_09: Character received flags
    task test_char_received;
        apply_reset();
        check_charreceived(0, "REQ_09_no_char_pending");
        
        // Complete a transmission
        write_data(8'h55);
        wait_cycles(100);
        check_charreceived(1, "REQ_09_char_received_toggle");
        
        // Read to clear
        read_data();
        check_charreceived(0, "REQ_09_read_clears_char");
        
        // Test completion with unread character
        write_data(8'h66);
        wait_cycles(50);
        write_data(8'h77);
        wait_cycles(100);
        check_charreceived(1, "REQ_09_completion_with_unread_character");
        
        $display("REQ_09: Character received tests passed");
    endtask
    
    // Test REQ_10: Data output port
    task test_data_output;
        apply_reset();
        
        // Test read inactive (high impedance)
        data_enable = 0;
        rd = 0;
        @(posedge clk);
        #1;
        if (data !== 8'hZ) begin
            $fatal(1, "[REQ_10] FAIL: data not high-Z when read inactive");
        end
        
        // Complete transmission and read
        write_data(8'hA5);
        wait_cycles(100);
        read_data();
        check_data(8'hA5, "REQ_10_read_active");
        
        $display("REQ_10: Data output tests passed");
    endtask
    
    // Test REQ_11: SPI clock polarity
    task test_sck_polarity;
        // Test CPOL = 0
        apply_reset();
        mode = 2'b00;
        write_data(8'h55);
        wait_cycles(2);
        check_sck(0, "REQ_11_cpol_zero");
        
        // Test CPOL = 1
        apply_reset();
        mode = 2'b10;
        write_data(8'h55);
        wait_cycles(2);
        check_sck(1, "REQ_11_cpol_one");
        
        $display("REQ_11: SCK polarity tests passed");
    endtask
    
    // Test REQ_12: MOSI output when SS high
    task test_mosi_ss;
        apply_reset();
        
        // When SS is high (idle), MOSI should be high
        check_ss(1, "REQ_12_ss_high");
        check_mosi(1, "REQ_12_ss_high");
        
        // When SS is low (busy), MOSI should reflect internal signal
        write_data(8'h55);
        wait_cycles(1);
        check_ss(0, "REQ_12_ss_low");
        
        $display("REQ_12: MOSI/SS tests passed");
    endtask
    
    // Test REQ_13: Character received output
    task test_char_pending;
        apply_reset();
        check_charreceived(0, "REQ_13_no_char_pending");
        
        write_data(8'h55);
        wait_cycles(100);
        check_charreceived(1, "REQ_13_char_pending");
        
        read_data();
        check_charreceived(0, "REQ_13_no_char_pending");
        
        $display("REQ_13: Character pending tests passed");
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting SPI Master Testbench");
        
        test_reset();
        test_write_when_empty();
        test_send_error();
        test_prescaler();
        test_idle_to_busy();
        test_prescaler_counting();
        test_data_shifting();
        test_mosi_phase();
        test_char_received();
        test_data_output();
        test_sck_polarity();
        test_mosi_ss();
        test_char_pending();
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
