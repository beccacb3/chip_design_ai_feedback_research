`timescale 1ns/1ps

module tb_REQ_08;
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
    task check_mosi_phase(input [7:0] expected_data, input logic lsb_first, input logic [1:0] spi_mode);
        int i;
        logic [7:0] expected_bit;
        logic drive_edge_is_posedge;
        
        // Determine driving edge based on SPI mode
        // CPOL=0, CPHA=0: drive on falling edge
        // CPOL=0, CPHA=1: drive on rising edge
        // CPOL=1, CPHA=0: drive on rising edge
        // CPOL=1, CPHA=1: drive on falling edge
        drive_edge_is_posedge = (spi_mode[0] ^ spi_mode[1]);
        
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
            
            // Wait for driving edge
            if (drive_edge_is_posedge) begin
                @(posedge sck);
                #2;
            end else begin
                @(negedge sck);
                #2;
            end
            
            // Sample MOSI after driving edge
            if (mosi !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_08] MOSI bit %0d mismatch: expected %b, got %b", i, expected_bit, mosi);
            end
            
            // Wait for next driving edge (skip last bit)
            if (i < 7) begin
                if (drive_edge_is_posedge) begin
                    @(negedge sck);
                end else begin
                    @(posedge sck);
                end
            end
        end
    endtask
    
    // Task to simulate slave response
    task slave_response(input [7:0] response_data, input logic lsb_first, input logic [1:0] spi_mode);
        int i;
        logic [7:0] response_bit;
        logic drive_edge_is_posedge;
        
        // Determine driving edge based on SPI mode
        drive_edge_is_posedge = (spi_mode[0] ^ spi_mode[1]);
        
        // Wait for transmission to start
        wait (ss == 1'b0);
        #10;
        
        // Provide response data
        for (i = 0; i < 8; i++) begin
            if (lsb_first)
                response_bit = response_data[i];
            else
                response_bit = response_data[7-i];
            
            // Drive MISO on the driving edge
            if (drive_edge_is_posedge) begin
                @(posedge sck);
                #1;
                miso = response_bit;
                @(negedge sck);
            end else begin
                @(negedge sck);
                #1;
                miso = response_bit;
                @(posedge sck);
            end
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
        check_mosi_phase(test_data, 0, mode);
        
        // Wait for completion
        wait_for_complete();
        
        // Verify SS deasserted
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_08] SS not deasserted after transmission complete");
        end
        
        // Verify return to idle
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_08] Buffer not empty after transmission");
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
        check_mosi_phase(test_data, 1, mode);
        
        // Wait for completion
        wait_for_complete();
        
        // Verify SS deasserted
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_08] SS not deasserted after transmission complete");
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
            slave_response(slave_data, 0, mode);
        join_none
        
        // Wait for transmission complete
        wait_for_complete();
        
        // Read received data
        read_data();
        #10;
        
        // Check received data
        if (data !== slave_data) begin
            $fatal(1, "FAIL: [REQ_08] Received data mismatch: expected %h, got %h", slave_data, data);
        end
        
        // Check charreceived
        if (charreceived !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_08] charreceived not asserted after word complete");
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
            $fatal(1, "FAIL: [REQ_08] SS not deasserted when no more data");
        end
        
        // Verify buffer empty
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_08] Buffer should be empty after single transmission");
        end
        
        // Verify idle state
        #20;
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_08] Module not returned to idle state");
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
            $fatal(1, "FAIL: [REQ_08] SS not asserted for queued data transmission");
        end
        
        // Wait for second transmission to complete
        wait_for_complete();
        
        // Verify SS deasserted after all data sent
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_08] SS not deasserted after all queued data sent");
        end
        
        // Verify buffer empty
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_08] Buffer not empty after all queued data sent");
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
            check_mosi_phase(test_data, 0, mode_val);
            
            // Wait for completion
            wait_for_complete();
            
            // Verify SS deasserted
            if (ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_08] SS not deasserted in mode %0d", m);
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
            check_mosi_phase(test_data, 0, mode);
            
            // Wait for completion
            wait_for_complete();
            
            // Verify SS deasserted
            if (ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_08] SS not deasserted with prescaler %0d", p);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_08] Testbench timeout");
    end
    
endmodule
