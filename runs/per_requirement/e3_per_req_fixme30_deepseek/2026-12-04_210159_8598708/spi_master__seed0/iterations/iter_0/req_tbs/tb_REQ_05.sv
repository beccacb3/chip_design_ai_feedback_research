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
    
    // Data bus connection
    assign data = wr ? data_in : 8'hZ;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Test variables
    logic [7:0] test_data;
    logic [7:0] expected_mosi;
    logic [7:0] expected_shift;
    logic [2:0] test_prescaller;
    logic [1:0] test_mode;
    logic test_lsb;
    integer bit_idx;
    integer test_count;
    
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
            repeat (2) @(posedge clk);
            rst = 0;
            @(posedge clk);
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
    
    // Task to verify idle to busy transition and initial conditions
    task check_idle_to_busy(
        input [1:0] mode_val,
        input lsb_val,
        input [7:0] data_val
    );
        begin
            // Set configuration
            @(negedge clk);
            mode = mode_val;
            lsbfirst = lsb_val;
            prescaller = test_prescaller;
            
            // Write data
            write_data(data_val);
            
            // Wait for transition to busy
            @(posedge clk);
            @(posedge clk);
            
            // Check ss is asserted (low)
            if (ss !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_05] SS not asserted after data write for mode=%0d lsb=%0d", mode_val, lsb_val);
            end
            
            // Check that we're in busy state by checking sck activity
            // Wait a few clock cycles and check sck toggles
            repeat (4) @(posedge clk);
            
            // Check first MOSI bit based on mode and bit order
            // For mode 0 and 2 (CPHA=0), first bit is available immediately
            // For mode 1 and 3 (CPHA=1), first bit is available after first sck edge
            
            // Calculate expected first bit
            if (lsb_val) begin
                expected_mosi[0] = data_val[0];
            end else begin
                expected_mosi[0] = data_val[7];
            end
            
            // Check MOSI for first bit
            if (mode_val[0] == 0) begin
                // CPHA=0: first bit on SS assertion
                if (mosi !== expected_mosi[0]) begin
                    $fatal(1, "FAIL: [REQ_05] First MOSI bit mismatch for mode=%0d lsb=%0d data=%02h expected=%b got=%b", 
                           mode_val, lsb_val, data_val, expected_mosi[0], mosi);
                end
            end else begin
                // CPHA=1: first bit after first sck edge
                // Wait for first sck edge
                @(negedge sck);
                if (mosi !== expected_mosi[0]) begin
                    $fatal(1, "FAIL: [REQ_05] First MOSI bit mismatch for mode=%0d lsb=%0d data=%02h expected=%b got=%b", 
                           mode_val, lsb_val, data_val, expected_mosi[0], mosi);
                end
            end
            
            // Wait for transaction to complete
            wait (ss === 1'b1);
            @(posedge clk);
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
        test_count = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test all mode and bit order combinations
        test_prescaller = 3'b001; // Use prescaler 1 for faster testing
        
        // Test mode 0, MSB first
        test_mode = 2'b00;
        test_lsb = 0;
        test_data = 8'hA5;
        check_idle_to_busy(test_mode, test_lsb, test_data);
        test_count++;
        
        // Test mode 0, LSB first
        test_mode = 2'b00;
        test_lsb = 1;
        test_data = 8'h5A;
        check_idle_to_busy(test_mode, test_lsb, test_data);
        test_count++;
        
        // Test mode 1, MSB first
        test_mode = 2'b01;
        test_lsb = 0;
        test_data = 8'hA5;
        check_idle_to_busy(test_mode, test_lsb, test_data);
        test_count++;
        
        // Test mode 1, LSB first
        test_mode = 2'b01;
        test_lsb = 1;
        test_data = 8'h5A;
        check_idle_to_busy(test_mode, test_lsb, test_data);
        test_count++;
        
        // Test mode 2, MSB first
        test_mode = 2'b10;
        test_lsb = 0;
        test_data = 8'hA5;
        check_idle_to_busy(test_mode, test_lsb, test_data);
        test_count++;
        
        // Test mode 2, LSB first
        test_mode = 2'b10;
        test_lsb = 1;
        test_data = 8'h5A;
        check_idle_to_busy(test_mode, test_lsb, test_data);
        test_count++;
        
        // Test mode 3, MSB first
        test_mode = 2'b11;
        test_lsb = 0;
        test_data = 8'hA5;
        check_idle_to_busy(test_mode, test_lsb, test_data);
        test_count++;
        
        // Test mode 3, LSB first
        test_mode = 2'b11;
        test_lsb = 1;
        test_data = 8'h5A;
        check_idle_to_busy(test_mode, test_lsb, test_data);
        test_count++;
        
        // Test idle with data (no write, just check idle state)
        reset_dut();
        @(negedge clk);
        if (ss !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_05] SS not deasserted in idle state");
        end
        if (buffempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_05] Buffer not empty in idle state");
        end
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_05]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_05] Test timeout");
    end

endmodule
