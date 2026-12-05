`timescale 1ns/1ps

module tb_REQ_05;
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
    
    // Data bus connection
    assign data = wr ? data_in : 8'hZ;
    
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
            miso = 0;
            prescaller = 3'b000;
            lsbfirst = 0;
            mode = 2'b00;
            data_in = 8'h00;
            @(negedge clk);
            rst = 0;
            @(negedge clk);
            @(negedge clk);
        end
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] data_val);
        begin
            @(negedge clk);
            data_in = data_val;
            wr = 1;
            @(negedge clk);
            wr = 0;
            data_in = 8'hZ;
        end
    endtask
    
    // Task to check idle to busy transition
    task check_idle_to_busy(input [2:0] presc, input lsbf, input [1:0] mode_val, input [7:0] test_data);
        begin
            // Wait for busy state (ss asserted)
            wait(ss === 1'b0);
            
            // Wait for shift register to be loaded and MOSI to be set
            @(negedge clk);
            @(negedge clk);
            
            // Check that sck is generated (not constant)
            if (mode_val[1] == 1'b0) begin
                // CPOL = 0, sck starts low
                if (sck !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_05] SCK not low for mode %0d", mode_val);
                end
            end else begin
                // CPOL = 1, sck starts high
                if (sck !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_05] SCK not high for mode %0d", mode_val);
                end
            end
            
            // Check first MOSI bit
            if (lsbf == 1'b1) begin
                // LSB first
                if (mosi !== test_data[0]) begin
                    $fatal(1, "FAIL: [REQ_05] MOSI not LSB for mode %0d, lsbfirst=%0d", mode_val, lsbf);
                end
            end else begin
                // MSB first
                if (mosi !== test_data[7]) begin
                    $fatal(1, "FAIL: [REQ_05] MOSI not MSB for mode %0d, lsbfirst=%0d", mode_val, lsbf);
                end
            end
            
            // Check buffempty is deasserted (buffer has data)
            if (buffempty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_05] buffempty not deasserted after data write");
            end
        end
    endtask
    
    // Task to wait for transmission completion
    task wait_for_completion();
        begin
            // Wait for ss to go high (idle state)
            wait(ss === 1'b1);
            @(negedge clk);
            @(negedge clk);
        end
    endtask
    
    // Task to test a specific mode and bit order combination
    task test_mode_combination(input [2:0] presc, input lsbf, input [1:0] mode_val, input [7:0] test_data);
        begin
            // Reset DUT
            reset_dut();
            
            // Configure parameters
            prescaller = presc;
            lsbfirst = lsbf;
            mode = mode_val;
            
            // Write data
            write_data(test_data);
            
            // Check idle to busy transition
            check_idle_to_busy(presc, lsbf, mode_val, test_data);
            
            // Wait for transmission to complete
            wait_for_completion();
            
            // Check that we returned to idle
            if (ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_05] SS not deasserted after transmission for mode %0d, lsbfirst=%0d", mode_val, lsbf);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 1;
        wr = 0;
        rd = 0;
        res_senderr = 0;
        miso = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        data_in = 8'h00;
        
        // Wait for reset
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        @(negedge clk);
        
        // Test idle_with_data scenario
        // Test mode 0, MSB first
        test_mode_combination(3'b000, 1'b0, 2'b00, 8'hA5);
        
        // Test mode 0, LSB first
        test_mode_combination(3'b000, 1'b1, 2'b00, 8'h5A);
        
        // Test mode 1, MSB first
        test_mode_combination(3'b001, 1'b0, 2'b01, 8'hA5);
        
        // Test mode 1, LSB first
        test_mode_combination(3'b001, 1'b1, 2'b01, 8'h5A);
        
        // Test mode 2, MSB first
        test_mode_combination(3'b010, 1'b0, 2'b10, 8'hA5);
        
        // Test mode 2, LSB first
        test_mode_combination(3'b010, 1'b1, 2'b10, 8'h5A);
        
        // Test mode 3, MSB first
        test_mode_combination(3'b011, 1'b0, 2'b11, 8'hA5);
        
        // Test mode 3, LSB first
        test_mode_combination(3'b011, 1'b1, 2'b11, 8'h5A);
        
        // Test with different prescaler values
        test_mode_combination(3'b100, 1'b0, 2'b00, 8'hA5);
        test_mode_combination(3'b101, 1'b1, 2'b01, 8'h5A);
        test_mode_combination(3'b110, 1'b0, 2'b10, 8'hA5);
        test_mode_combination(3'b111, 1'b1, 2'b11, 8'h5A);
        
        // All tests passed
        $display("PASS: [REQ_05]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_05] Test timeout");
    end

endmodule
