`timescale 1ns/1ps

module tb_REQ_04;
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
    logic [7:0] expected_data;
    logic [7:0] received_data;
    logic [7:0] test_data;
    logic [7:0] expected_output;
    logic [7:0] actual_output;
    logic [7:0] shift_reg_out;
    logic [7:0] shift_reg_in;
    logic [7:0] input_buffer;
    logic [7:0] output_buffer;
    logic [7:0] prescaller_cnt;
    logic [7:0] prescdemux;
    logic [7:0] sckint;
    logic [7:0] state;
    logic [7:0] inbufffullp;
    logic [7:0] inbufffulln;
    logic [7:0] charreceivedp;
    logic [7:0] charreceivedn;
    logic [7:0] prescallerbuff;
    logic [7:0] prescallerint;
    logic [7:0] lsbfirstint;
    logic [7:0] modeint;
    logic [7:0] _mosi;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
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
    
    // Task to reset DUT
    task reset_dut();
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            data = 8'h00;
            prescaller = 3'b000;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            res_senderr = 0;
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
            @(posedge clk);
            #1;
            data = write_val;
            wr = 1;
            @(posedge clk);
            #1;
            wr = 0;
            data = 8'h00;
        end
    endtask
    
    // Task to read data from DUT
    task read_data();
        begin
            @(posedge clk);
            #1;
            rd = 1;
            @(posedge clk);
            #1;
            rd = 0;
        end
    endtask
    
    // Task to wait for transmission completion
    task wait_for_transmission();
        begin
            // Wait for busy state to complete
            wait (ss == 1);
            @(posedge clk);
            #1;
        end
    endtask
    
    // Task to check prescaler mapping
    task check_prescaler_mapping(input [2:0] prescaler_val, input [7:0] expected_terminal);
        logic [7:0] observed_terminal;
        logic [7:0] observed_prescdemux;
        logic [7:0] observed_prescaller_cnt;
        logic [7:0] observed_sckint;
        logic [7:0] observed_state;
        logic [7:0] observed_inbufffullp;
        logic [7:0] observed_inbufffulln;
        logic [7:0] observed_charreceivedp;
        logic [7:0] observed_charreceivedn;
        logic [7:0] observed_prescallerbuff;
        logic [7:0] observed_prescallerint;
        logic [7:0] observed_lsbfirstint;
        logic [7:0] observed_modeint;
        logic [7:0] observed_mosi;
        
        begin
            // Reset DUT
            reset_dut();
            
            // Set prescaler value
            prescaller = prescaler_val;
            lsbfirst = 0;
            mode = 2'b00;
            
            // Write test data
            test_data = 8'hA5;
            write_data(test_data);
            
            // Wait for transmission to start
            @(posedge clk);
            #1;
            
            // Sample internal signals
            observed_prescdemux = dut.prescdemux;
            observed_prescaller_cnt = dut.prescaller_cnt;
            observed_sckint = dut.sckint;
            observed_state = dut.state;
            observed_inbufffullp = dut.inbufffullp;
            observed_inbufffulln = dut.inbufffulln;
            observed_charreceivedp = dut.charreceivedp;
            observed_charreceivedn = dut.charreceivedn;
            observed_prescallerbuff = dut.prescallerbuff;
            observed_prescallerint = dut.prescallerint;
            observed_lsbfirstint = dut.lsbfirstint;
            observed_modeint = dut.modeint;
            observed_mosi = dut._mosi;
            
            // Check prescaler mapping
            if (observed_prescdemux !== expected_terminal) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: Expected terminal count %0d, got %0d", 
                       prescaler_val, expected_terminal, observed_prescdemux);
            end
            
            // Check that counter starts at 0
            if (observed_prescaller_cnt !== 0) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: Counter should start at 0, got %0d", 
                       prescaler_val, observed_prescaller_cnt);
            end
            
            // Check that state is busy
            if (observed_state !== 1) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: State should be busy (1), got %0d", 
                       prescaler_val, observed_state);
            end
            
            // Check that input buffer is full
            if (observed_inbufffullp !== 1) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: Input buffer should be full, got %0d", 
                       prescaler_val, observed_inbufffullp);
            end
            
            // Check that prescaler buffer matches input
            if (observed_prescallerbuff !== prescaler_val) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: Prescaler buffer mismatch, got %0d", 
                       prescaler_val, observed_prescallerbuff);
            end
            
            // Check that prescaler internal matches input
            if (observed_prescallerint !== prescaler_val) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: Prescaler internal mismatch, got %0d", 
                       prescaler_val, observed_prescallerint);
            end
            
            // Check that lsbfirst internal matches input
            if (observed_lsbfirstint !== 0) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: lsbfirst internal mismatch, got %0d", 
                       prescaler_val, observed_lsbfirstint);
            end
            
            // Check that mode internal matches input
            if (observed_modeint !== 0) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: mode internal mismatch, got %0d", 
                       prescaler_val, observed_modeint);
            end
            
            // Check that mosi is high when not transmitting
            if (observed_mosi !== 1) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: mosi should be high when idle, got %0d", 
                       prescaler_val, observed_mosi);
            end
            
            // Wait for transmission to complete
            wait_for_transmission();
            
            // Check that charreceived is set
            if (charreceived !== 1) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: charreceived should be set after transmission", 
                       prescaler_val);
            end
            
            // Read received data
            read_data();
            
            // Check that buffer is empty after read
            if (buffempty !== 1) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: buffer should be empty after read", 
                       prescaler_val);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 0;
        wr = 0;
        rd = 0;
        data = 8'h00;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        
        // Test all prescaler values
        // Prescaler 0 -> terminal count 1
        check_prescaler_mapping(3'b000, 8'd1);
        
        // Prescaler 1 -> terminal count 3
        check_prescaler_mapping(3'b001, 8'd3);
        
        // Prescaler 2 -> terminal count 7
        check_prescaler_mapping(3'b010, 8'd7);
        
        // Prescaler 3 -> terminal count 15
        check_prescaler_mapping(3'b011, 8'd15);
        
        // Prescaler 4 -> terminal count 31
        check_prescaler_mapping(3'b100, 8'd31);
        
        // Prescaler 5 -> terminal count 63
        check_prescaler_mapping(3'b101, 8'd63);
        
        // Prescaler 6 -> terminal count 127
        check_prescaler_mapping(3'b110, 8'd127);
        
        // Prescaler 7 -> terminal count 255
        check_prescaler_mapping(3'b111, 8'd255);
        
        // Test fallback terminal count (should be 1)
        // This is tested by prescaler 0 which maps to 1
        
        $display("PASS: [REQ_04]");
        $finish;
    end
    
    // Monitor for unexpected errors
    always @(posedge clk) begin
        if (senderr) begin
            $fatal(1, "FAIL: [REQ_04] Unexpected senderr asserted");
        end
    end
    
endmodule
