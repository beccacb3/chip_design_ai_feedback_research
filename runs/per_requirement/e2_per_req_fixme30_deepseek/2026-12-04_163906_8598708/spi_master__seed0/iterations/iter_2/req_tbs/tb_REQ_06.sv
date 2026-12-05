module tb_REQ_06;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;  // Changed to wire for inout port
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
    logic [7:0] data_drive;  // Data to drive on the bus
    logic [7:0] read_data;
    logic [7:0] test_data;
    logic [7:0] clk_count;
    logic prev_sck;
    logic [7:0] sck_period;
    logic [7:0] expected_period;
    
    // Continuous assignment for bidirectional data port
    assign data = (wr) ? data_drive : 8'hzz;
    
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
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        data_drive = 8'h00;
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
    task wait_for_transmission;
        // Wait for busy state to complete
        wait (ss == 1'b1);
        // Wait for charreceived to pulse
        wait (charreceived == 1'b1);
        @(posedge clk);
        #1;
    endtask
    
    // Task to verify sck period for a given prescaler value
    task verify_sck_period(input [2:0] presc_val, input [7:0] exp_period);
        // Write data to start transmission
        test_data = 8'hA5;
        write_data(test_data);
        
        // Wait for transmission to start
        wait (ss == 1'b0);
        
        // Monitor sck transitions
        clk_count = 0;
        prev_sck = sck;
        sck_period = 0;
        expected_period = exp_period;
        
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
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset_dut();
        
        // Test 1: prescaler = 3, prescdemux = 4
        prescaller = 3'b011;
        lsbfirst = 0;
        mode = 2'b00;
        verify_sck_period(3'b011, 8'd4);
        
        // Test 2: prescaler = 1, prescdemux = 2
        reset_dut();
        prescaller = 3'b001;
        lsbfirst = 0;
        mode = 2'b00;
        verify_sck_period(3'b001, 8'd2);
        
        // Test 3: prescaler = 7, prescdemux = 128
        reset_dut();
        prescaller = 3'b111;
        lsbfirst = 0;
        mode = 2'b00;
        verify_sck_period(3'b111, 8'd128);
        
        // Test 4: prescaler = 0, prescdemux = 1
        reset_dut();
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        verify_sck_period(3'b000, 8'd1);
        
        // Test 5: prescaler = 2, prescdemux = 4, mode 1
        reset_dut();
        prescaller = 3'b010;
        lsbfirst = 0;
        mode = 2'b01;
        verify_sck_period(3'b010, 8'd4);
        
        // Test 6: prescaler = 3, prescdemux = 8, LSB first, mode 2
        reset_dut();
        prescaller = 3'b011;
        lsbfirst = 1;
        mode = 2'b10;
        verify_sck_period(3'b011, 8'd8);
        
        // All tests passed
        $display("PASS: [REQ_06]");
        $finish;
    end
    
endmodule
