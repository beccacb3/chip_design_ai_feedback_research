`timescale 1ns/1ps

module tb_REQ_04;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic [7:0] data_drive;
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
    logic [7:0] test_data;
    logic [7:0] expected_terminal_count;
    logic [31:0] sck_edges;
    logic [31:0] time_elapsed;
    logic [31:0] expected_sck_edges;
    logic [31:0] actual_sck_edges;
    logic [7:0] prescaler_val;
    
    // Drive data bus
    assign data = (wr) ? data_drive : 8'hzz;
    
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
    
    // Task to initialize signals
    task initialize_signals;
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
            #20;
            rst = 0;
            #10;
        end
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] write_val);
        begin
            @(negedge clk);
            data_drive = write_val;
            wr = 1;
            @(negedge clk);
            wr = 0;
            data_drive = 8'h00;
        end
    endtask
    
    // Task to get expected terminal count
    function automatic [7:0] get_expected_terminal_count(input [2:0] prescaler_val);
        case (prescaler_val)
            3'b000: get_expected_terminal_count = 8'd1;
            3'b001: get_expected_terminal_count = 8'd3;
            3'b010: get_expected_terminal_count = 8'd7;
            3'b011: get_expected_terminal_count = 8'd15;
            3'b100: get_expected_terminal_count = 8'd31;
            3'b101: get_expected_terminal_count = 8'd63;
            3'b110: get_expected_terminal_count = 8'd127;
            3'b111: get_expected_terminal_count = 8'd255;
            default: get_expected_terminal_count = 8'd1;
        endcase
    endfunction
    
    // Task to measure SCK period in clock cycles
    task measure_sck_period(output [31:0] period_cycles);
        begin
            logic [31:0] high_count;
            logic [31:0] low_count;
            logic [31:0] total;
            logic sck_prev;
            
            high_count = 0;
            low_count = 0;
            total = 0;
            
            // Wait for first rising edge of sck
            wait(sck === 1'b1);
            
            // Measure high time
            while (sck === 1'b1) begin
                @(posedge clk);
                high_count++;
            end
            
            // Measure low time
            while (sck === 1'b0) begin
                @(posedge clk);
                low_count++;
            end
            
            total = high_count + low_count;
            period_cycles = total;
        end
    endtask
    
    // Task to verify prescaler terminal count
    task verify_prescaler_terminal_count(input [2:0] prescaler_val);
        begin
            logic [7:0] expected_count;
            logic [31:0] expected_period;
            logic [31:0] observed_period;
            logic [31:0] timeout_count;
            logic [7:0] data_to_send;
            
            // Reset DUT
            rst = 1;
            #20;
            rst = 0;
            #10;
            
            // Set prescaler
            prescaller = prescaler_val;
            expected_count = get_expected_terminal_count(prescaler_val);
            
            // Write data to start transmission
            data_to_send = 8'hA5;
            write_data(data_to_send);
            
            // Wait for transmission to start and sck to toggle
            #20;
            
            // Measure sck period
            measure_sck_period(observed_period);
            
            // Expected period: 2 * terminal_count (counter goes 0 to terminal_count-1)
            expected_period = 2 * expected_count;
            
            // Check if measured period matches expected
            if (observed_period != expected_period) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: expected sck period %0d cycles, got %0d cycles", 
                       prescaler_val, expected_period, observed_period);
            end
            
            // Wait for transmission to complete with timeout
            timeout_count = 0;
            while (charreceived !== 1'b1) begin
                @(posedge clk);
                timeout_count++;
                if (timeout_count > 10000) begin
                    $fatal(1, "FAIL: [REQ_04] charreceived not set for prescaler %0d (timeout)", prescaler_val);
                end
            end
            
            // Check no senderr
            if (senderr === 1'b1) begin
                $fatal(1, "FAIL: [REQ_04] senderr asserted for prescaler %0d", prescaler_val);
            end
            
            // Wait for charreceived to clear
            #50;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        initialize_signals();
        
        // Test all prescaler values
        // prescaler_zero (terminal count 1)
        $display("Testing prescaler_zero (terminal count 1)");
        verify_prescaler_terminal_count(3'b000);
        #20;
        
        // prescaler_one (terminal count 3)
        $display("Testing prescaler_one (terminal count 3)");
        verify_prescaler_terminal_count(3'b001);
        #20;
        
        // prescaler_two (terminal count 7)
        $display("Testing prescaler_two (terminal count 7)");
        verify_prescaler_terminal_count(3'b010);
        #20;
        
        // prescaler_three (terminal count 15)
        $display("Testing prescaler_three (terminal count 15)");
        verify_prescaler_terminal_count(3'b011);
        #20;
        
        // prescaler_four (terminal count 31)
        $display("Testing prescaler_four (terminal count 31)");
        verify_prescaler_terminal_count(3'b100);
        #20;
        
        // prescaler_five (terminal count 63)
        $display("Testing prescaler_five (terminal count 63)");
        verify_prescaler_terminal_count(3'b101);
        #20;
        
        // prescaler_six (terminal count 127)
        $display("Testing prescaler_six (terminal count 127)");
        verify_prescaler_terminal_count(3'b110);
        #20;
        
        // prescaler_seven (terminal count 255)
        $display("Testing prescaler_seven (terminal count 255)");
        verify_prescaler_terminal_count(3'b111);
        #20;
        
        // Test fallback terminal count (should be 1 for invalid values)
        // Since prescaller is 3 bits, all values 0-7 are valid
        // But we can test the fallback by checking prescaler_zero behavior
        $display("Testing fallback terminal count (should be 1)");
        verify_prescaler_terminal_count(3'b000);
        #20;
        
        $display("PASS: [REQ_04]");
        $finish;
    end
    
    // Monitor for unexpected errors
    always @(posedge clk) begin
        if (senderr === 1'b1 && rst === 1'b0) begin
            $fatal(1, "FAIL: [REQ_04] Unexpected senderr asserted");
        end
    end
    
endmodule
