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
    
    // Bidirectional data port handling
    assign data = (wr) ? data_drive : 8'hz;
    
    // Testbench control
    integer test_count;
    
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
    task automatic reset_dut();
        begin
            rst = 1;
            wr = 0;
            rd = 0;
            data_drive = 8'h00;
            prescaller = 3'b000;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            res_senderr = 0;
            @(negedge clk);
            rst = 0;
            @(negedge clk);
        end
    endtask
    
    // Task to write data to DUT
    task automatic write_data(input [7:0] write_val);
        begin
            @(negedge clk);
            data_drive = write_val;
            wr = 1;
            @(negedge clk);
            wr = 0;
            data_drive = 8'h00;
        end
    endtask
    
    // Task to wait for transmission completion
    task automatic wait_for_transmission();
        begin
            // Wait for charreceived to pulse
            @(posedge charreceived);
            @(negedge clk);
        end
    endtask
    
    // Task to verify prescaler timing
    task automatic check_prescaler_timing(input [2:0] prescaler_val, input integer expected_terminal_count);
        integer sck_period;
        integer expected_period;
        logic [7:0] test_data;
        time first_sck_time;
        time second_sck_time;
        time start_time;
        
        begin
            // Reset DUT
            reset_dut();
            
            // Set up test parameters
            prescaller = prescaler_val;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            
            // Write test data
            test_data = 8'hA5;
            write_data(test_data);
            
            // Wait for transmission to start and first SCK edge
            @(negedge clk);
            @(posedge sck);
            first_sck_time = $time;
            
            // Wait for second SCK edge
            @(posedge sck);
            second_sck_time = $time;
            
            // Calculate period
            sck_period = second_sck_time - first_sck_time;
            
            // Expected period: 2 * (terminal_count + 1) * clock_period
            // Clock period is 10ns (5ns high, 5ns low)
            expected_period = 2 * (expected_terminal_count + 1) * 10;
            
            // Allow tolerance of 2ns
            if (sck_period < (expected_period - 2) || sck_period > (expected_period + 2)) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: SCK period = %0t ns, expected ~%0d ns", 
                       prescaler_val, sck_period, expected_period);
            end
            
            // Wait for transmission to complete
            wait_for_transmission();
            
            // Verify charreceived was set
            if (charreceived !== 1) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: charreceived not set after transmission", 
                       prescaler_val);
            end
            
            $display("INFO: [REQ_04] Prescaler %0d: SCK period = %0t ns (expected ~%0d ns)", 
                     prescaler_val, sck_period, expected_period);
        end
    endtask
    
    // Task to verify SCK edge count
    task automatic check_sck_edges(input [2:0] prescaler_val);
        integer sck_edges;
        logic [7:0] test_data;
        
        begin
            // Reset DUT
            reset_dut();
            
            // Set up test parameters
            prescaller = prescaler_val;
            lsbfirst = 0;
            mode = 2'b00;
            miso = 0;
            
            // Write test data
            test_data = 8'hA5;
            write_data(test_data);
            
            // Wait for transmission to start
            @(negedge clk);
            
            // Count SCK edges during transmission
            sck_edges = 0;
            
            // Wait for transmission to complete
            fork
                begin
                    // Monitor SCK edges
                    forever begin
                        @(posedge sck);
                        sck_edges = sck_edges + 1;
                    end
                end
                begin
                    // Wait for transmission completion
                    wait_for_transmission();
                    disable fork;
                end
            join
            
            // Check that we got exactly 8 SCK edges (8 bits per word)
            if (sck_edges != 8) begin
                $fatal(1, "FAIL: [REQ_04] Prescaler %0d: Expected 8 SCK edges, got %0d", 
                       prescaler_val, sck_edges);
            end
            
            $display("INFO: [REQ_04] Prescaler %0d: SCK edges = %0d (expected 8)", 
                     prescaler_val, sck_edges);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        test_count = 0;
        
        // Test all prescaler values for timing
        // Prescaler 0: terminal count = 1
        check_prescaler_timing(3'b000, 1);
        test_count++;
        
        // Prescaler 1: terminal count = 3
        check_prescaler_timing(3'b001, 3);
        test_count++;
        
        // Prescaler 2: terminal count = 7
        check_prescaler_timing(3'b010, 7);
        test_count++;
        
        // Prescaler 3: terminal count = 15
        check_prescaler_timing(3'b011, 15);
        test_count++;
        
        // Prescaler 4: terminal count = 31
        check_prescaler_timing(3'b100, 31);
        test_count++;
        
        // Prescaler 5: terminal count = 63
        check_prescaler_timing(3'b101, 63);
        test_count++;
        
        // Prescaler 6: terminal count = 127
        check_prescaler_timing(3'b110, 127);
        test_count++;
        
        // Prescaler 7: terminal count = 255
        check_prescaler_timing(3'b111, 255);
        test_count++;
        
        // Verify SCK edge counts for each prescaler
        check_sck_edges(3'b000);
        test_count++;
        
        check_sck_edges(3'b001);
        test_count++;
        
        check_sck_edges(3'b010);
        test_count++;
        
        check_sck_edges(3'b011);
        test_count++;
        
        check_sck_edges(3'b100);
        test_count++;
        
        check_sck_edges(3'b101);
        test_count++;
        
        check_sck_edges(3'b110);
        test_count++;
        
        check_sck_edges(3'b111);
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_04]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_04] Testbench timeout");
    end

endmodule
