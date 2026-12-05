module tb_REQ_06;
    // DUT interface signals
    logic clk;
    logic rst;
    logic [7:0] data;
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
    
    // Testbench control signals
    logic [7:0] read_data;
    logic [7:0] expected_data;
    logic [7:0] test_data;
    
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
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        data = 8'h00;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] write_val);
        @(negedge clk);
        data = write_val;
        wr = 1;
        @(posedge clk);
        #1;
        wr = 0;
        data = 8'hzz;
    endtask
    
    // Task to read data from DUT
    task read_data_from_dut(output [7:0] read_val);
        @(negedge clk);
        rd = 1;
        @(posedge clk);
        #1;
        read_val = data;
        rd = 0;
    endtask
    
    // Task to wait for transmission completion
    task wait_for_transmission();
        // Wait for busy state to complete
        wait (ss == 1'b1);
        // Wait for charreceived to pulse
        wait (charreceived == 1'b1);
        @(posedge clk);
        #1;
    endtask
    
    // Test 1: Verify prescaler counter increments and resets correctly
    // This test checks that during busy state, the prescaler counter
    // increments until it reaches the demultiplexed prescaler value,
    // then resets and increments the SPI clock counter
    initial begin
        // Initialize signals
        reset_dut();
        
        // Test with prescaler = 3 (binary 011)
        // This means prescdemux should be 4 (2^2)
        // SPI clock should toggle every 4 clock cycles
        prescaller = 3'b011;
        lsbfirst = 0;
        mode = 2'b00;
        
        // Write data to start transmission
        test_data = 8'hA5;
        write_data(test_data);
        
        // Wait for transmission to start (busy state)
        wait (ss == 1'b0);
        
        // Monitor sck transitions to verify prescaler behavior
        // Count clock cycles between sck edges
        logic [7:0] clk_count;
        logic prev_sck;
        logic [7:0] sck_period;
        logic [7:0] expected_period;
        
        // Initialize monitoring variables
        clk_count = 0;
        prev_sck = sck;
        sck_period = 0;
        expected_period = 4; // For prescaler=3, prescdemux=4
        
        // Wait for first sck edge
        wait (sck != prev_sck);
        prev_sck = sck;
        
        // Count clock cycles until next sck edge
        fork
            begin
                // Monitor sck period
                forever begin
                    @(posedge clk);
                    #1;
                    clk_count++;
                    if (sck != prev_sck) begin
                        sck_period = clk_count;
                        clk_count = 0;
                        prev_sck = sck;
                        
                        // Check if sck period matches expected
                        if (sck_period != expected_period) begin
                            $fatal(1, "FAIL: [REQ_06] sck period mismatch. Expected %0d, got %0d", 
                                   expected_period, sck_period);
                        end
                    end
                end
            end
            begin
                // Wait for transmission to complete
                wait_for_transmission();
                disable fork;
            end
        join
        
        // Verify received data
        read_data_from_dut(read_data);
        if (read_data !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_06] Received data mismatch. Expected 8'h00, got %h", read_data);
        end
        
        // Test 2: Verify prescaler counter behavior with different prescaler value
        reset_dut();
        
        // Test with prescaler = 1 (binary 001)
        // This means prescdemux should be 2 (2^1)
        // SPI clock should toggle every 2 clock cycles
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        
        // Write data to start transmission
        test_data = 8'h5A;
        write_data(test_data);
        
        // Wait for transmission to start
        wait (ss == 1'b0);
        
        // Monitor sck transitions
        clk_count = 0;
        prev_sck = sck;
        sck_period = 0;
        expected_period = 2; // For prescaler=1, prescdemux=2
        
        // Wait for first sck edge
        wait (sck != prev_sck);
        prev_sck = sck;
        
        // Count clock cycles until next sck edge
        fork
            begin
                // Monitor sck period
                forever begin
                    @(posedge clk);
                    #1;
                    clk_count++;
                    if (sck != prev_sck) begin
                        sck_period = clk_count;
                        clk_count = 0;
                        prev_sck = sck;
                        
                        // Check if sck period matches expected
                        if (sck_period != expected_period) begin
                            $fatal(1, "FAIL: [REQ_06] sck period mismatch. Expected %0d, got %0d", 
                                   expected_period, sck_period);
                        end
                    end
                end
            end
            begin
                // Wait for transmission to complete
                wait_for_transmission();
                disable fork;
            end
        join
        
        // Verify received data
        read_data_from_dut(read_data);
        if (read_data !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_06] Received data mismatch. Expected 8'h00, got %h", read_data);
        end
        
        // Test 3: Verify prescaler counter with maximum prescaler value
        reset_dut();
        
        // Test with prescaler = 7 (binary 111)
        // This means prescdemux should be 128 (2^7)
        // SPI clock should toggle every 128 clock cycles
        prescaller = 3'b111;
        lsbfirst = 0;
        mode = 2'b00;
        
        // Write data to start transmission
        test_data = 8'h3C;
        write_data(test_data);
        
        // Wait for transmission to start
        wait (ss == 1'b0);
        
        // Monitor sck transitions
        clk_count = 0;
        prev_sck = sck;
        sck_period = 0;
        expected_period = 128; // For prescaler=7, prescdemux=128
        
        // Wait for first sck edge
        wait (sck != prev_sck);
        prev_sck = sck;
        
        // Count clock cycles until next sck edge
        fork
            begin
                // Monitor sck period
                forever begin
                    @(posedge clk);
                    #1;
                    clk_count++;
                    if (sck != prev_sck) begin
                        sck_period = clk_count;
                        clk_count = 0;
                        prev_sck = sck;
                        
                        // Check if sck period matches expected
                        if (sck_period != expected_period) begin
                            $fatal(1, "FAIL: [REQ_06] sck period mismatch. Expected %0d, got %0d", 
                                   expected_period, sck_period);
                        end
                    end
                end
            end
            begin
                // Wait for transmission to complete
                wait_for_transmission();
                disable fork;
            end
        join
        
        // Verify received data
        read_data_from_dut(read_data);
        if (read_data !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_06] Received data mismatch. Expected 8'h00, got %h", read_data);
        end
        
        // Test 4: Verify prescaler counter with prescaler = 0
        reset_dut();
        
        // Test with prescaler = 0 (binary 000)
        // This means prescdemux should be 1 (2^0)
        // SPI clock should toggle every 1 clock cycle
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        
        // Write data to start transmission
        test_data = 8'hF0;
        write_data(test_data);
        
        // Wait for transmission to start
        wait (ss == 1'b0);
        
        // Monitor sck transitions
        clk_count = 0;
        prev_sck = sck;
        sck_period = 0;
        expected_period = 1; // For prescaler=0, prescdemux=1
        
        // Wait for first sck edge
        wait (sck != prev_sck);
        prev_sck = sck;
        
        // Count clock cycles until next sck edge
        fork
            begin
                // Monitor sck period
                forever begin
                    @(posedge clk);
                    #1;
                    clk_count++;
                    if (sck != prev_sck) begin
                        sck_period = clk_count;
                        clk_count = 0;
                        prev_sck = sck;
                        
                        // Check if sck period matches expected
                        if (sck_period != expected_period) begin
                            $fatal(1, "FAIL: [REQ_06] sck period mismatch. Expected %0d, got %0d", 
                                   expected_period, sck_period);
                        end
                    end
                end
            end
            begin
                // Wait for transmission to complete
                wait_for_transmission();
                disable fork;
            end
        join
        
        // Verify received data
        read_data_from_dut(read_data);
        if (read_data !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_06] Received data mismatch. Expected 8'h00, got %h", read_data);
        end
        
        // Test 5: Verify prescaler counter with different SPI modes
        // Test mode 1 (CPOL=0, CPHA=1)
        reset_dut();
        
        prescaller = 3'b010; // prescdemux = 4
        lsbfirst = 0;
        mode = 2'b01;
        
        // Write data to start transmission
        test_data = 8'hAA;
        write_data(test_data);
        
        // Wait for transmission to start
        wait (ss == 1'b0);
        
        // Monitor sck transitions
        clk_count = 0;
        prev_sck = sck;
        sck_period = 0;
        expected_period = 4; // For prescaler=2, prescdemux=4
        
        // Wait for first sck edge
        wait (sck != prev_sck);
        prev_sck = sck;
        
        // Count clock cycles until next sck edge
        fork
            begin
                // Monitor sck period
                forever begin
                    @(posedge clk);
                    #1;
                    clk_count++;
                    if (sck != prev_sck) begin
                        sck_period = clk_count;
                        clk_count = 0;
                        prev_sck = sck;
                        
                        // Check if sck period matches expected
                        if (sck_period != expected_period) begin
                            $fatal(1, "FAIL: [REQ_06] sck period mismatch. Expected %0d, got %0d", 
                                   expected_period, sck_period);
                        end
                    end
                end
            end
            begin
                // Wait for transmission to complete
                wait_for_transmission();
                disable fork;
            end
        join
        
        // Verify received data
        read_data_from_dut(read_data);
        if (read_data !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_06] Received data mismatch. Expected 8'h00, got %h", read_data);
        end
        
        // Test 6: Verify prescaler counter with LSB first
        reset_dut();
        
        prescaller = 3'b011; // prescdemux = 8
        lsbfirst = 1;
        mode = 2'b10;
        
        // Write data to start transmission
        test_data = 8'h55;
        write_data(test_data);
        
        // Wait for transmission to start
        wait (ss == 1'b0);
        
        // Monitor sck transitions
        clk_count = 0;
        prev_sck = sck;
        sck_period = 0;
        expected_period = 8; // For prescaler=3, prescdemux=8
        
        // Wait for first sck edge
        wait (sck != prev_sck);
        prev_sck = sck;
        
        // Count clock cycles until next sck edge
        fork
            begin
                // Monitor sck period
                forever begin
                    @(posedge clk);
                    #1;
                    clk_count++;
                    if (sck != prev_sck) begin
                        sck_period = clk_count;
                        clk_count = 0;
                        prev_sck = sck;
                        
                        // Check if sck period matches expected
                        if (sck_period != expected_period) begin
                            $fatal(1, "FAIL: [REQ_06] sck period mismatch. Expected %0d, got %0d", 
                                   expected_period, sck_period);
                        end
                    end
                end
            end
            begin
                // Wait for transmission to complete
                wait_for_transmission();
                disable fork;
            end
        join
        
        // Verify received data
        read_data_from_dut(read_data);
        if (read_data !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_06] Received data mismatch. Expected 8'h00, got %h", read_data);
        end
        
        // All tests passed
        $display("PASS: [REQ_06]");
        $finish;
    end
    
endmodule
