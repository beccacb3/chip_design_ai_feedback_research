`timescale 1ns/1ps

module tb_REQ_11;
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
    
    // Testbench control
    integer error_count = 0;
    logic [7:0] test_data;
    
    // Bidirectional data bus control
    assign data = (wr) ? data_drive : 8'hZ;
    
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
    task reset_dut;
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
            @(negedge clk);
        end
    endtask
    
    // Task to wait for SPI transaction completion
    task wait_for_transaction;
        begin
            // Wait for busy state to complete
            wait (ss == 1'b1);
            // Wait a few more clocks for output buffer update
            repeat (4) @(negedge clk);
        end
    endtask
    
    // Task to check SCK polarity for CPOL=0
    task check_cpol_zero;
        integer i;
        begin
            $display("Testing CPOL=0 (mode=2'b00)");
            
            // Reset DUT
            reset_dut();
            
            // Configure for CPOL=0
            mode = 2'b00;
            prescaller = 3'b001; // Divide by 2
            lsbfirst = 0;
            
            // Wait for mode to propagate
            @(negedge clk);
            @(negedge clk);
            
            // Write data to start transaction
            @(negedge clk);
            data_drive = 8'hA5;
            wr = 1;
            @(negedge clk);
            wr = 0;
            
            // Wait for transaction to start
            wait (ss == 1'b0);
            
            // Check SCK during transaction
            // For CPOL=0, SCK should be 0 when idle and toggle during data
            for (i = 0; i < 20; i++) begin
                @(posedge clk);
                // SCK should be low at start of each bit period
                if (sck !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_11] CPOL=0: SCK should be low, got %b at sample %0d", sck, i);
                end
                @(negedge clk);
                // SCK should toggle during data transmission
                if (i < 16) begin
                    if (sck !== 1'b1) begin
                        $fatal(1, "FAIL: [REQ_11] CPOL=0: SCK should be high during data, got %b at sample %0d", sck, i);
                    end
                end
            end
            
            // Wait for transaction completion
            wait_for_transaction();
            
            // Verify SCK returns to low after transaction
            if (sck !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_11] CPOL=0: SCK should return to low after transaction");
            end
            
            $display("CPOL=0 test completed successfully");
        end
    endtask
    
    // Task to check SCK polarity for CPOL=1
    task check_cpol_one;
        integer i;
        begin
            $display("Testing CPOL=1 (mode=2'b10)");
            
            // Reset DUT
            reset_dut();
            
            // Configure for CPOL=1
            mode = 2'b10;
            prescaller = 3'b001; // Divide by 2
            lsbfirst = 0;
            
            // Wait for mode to propagate
            @(negedge clk);
            @(negedge clk);
            
            // Write data to start transaction
            @(negedge clk);
            data_drive = 8'h5A;
            wr = 1;
            @(negedge clk);
            wr = 0;
            
            // Wait for transaction to start
            wait (ss == 1'b0);
            
            // Check SCK during transaction
            // For CPOL=1, SCK should be high when idle and toggle during data
            for (i = 0; i < 20; i++) begin
                @(posedge clk);
                // SCK should be high at start of each bit period
                if (sck !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_11] CPOL=1: SCK should be high, got %b at sample %0d", sck, i);
                end
                @(negedge clk);
                // SCK should toggle during data transmission
                if (i < 16) begin
                    if (sck !== 1'b0) begin
                        $fatal(1, "FAIL: [REQ_11] CPOL=1: SCK should be low during data, got %b at sample %0d", sck, i);
                    end
                end
            end
            
            // Wait for transaction completion
            wait_for_transaction();
            
            // Verify SCK returns to high after transaction
            if (sck !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_11] CPOL=1: SCK should return to high after transaction");
            end
            
            $display("CPOL=1 test completed successfully");
        end
    endtask
    
    // Task to check SCK frequency with different prescalers
    task check_prescaler_frequency;
        integer i;
        integer high_count, low_count;
        logic prev_sck;
        begin
            $display("Testing SCK frequency with different prescalers");
            
            // Test with prescaler = 1 (divide by 2)
            reset_dut();
            mode = 2'b00;
            prescaller = 3'b001;
            lsbfirst = 0;
            
            @(negedge clk);
            @(negedge clk);
            
            @(negedge clk);
            data_drive = 8'hFF;
            wr = 1;
            @(negedge clk);
            wr = 0;
            
            wait (ss == 1'b0);
            
            // Count SCK transitions for one bit period
            high_count = 0;
            low_count = 0;
            prev_sck = sck;
            
            // Sample for 20 clock cycles
            for (i = 0; i < 20; i++) begin
                @(posedge clk);
                if (sck == 1'b1) high_count++;
                else low_count++;
            end
            
            // With prescaler=1, SCK should toggle every 2 clocks
            if (high_count < 5 || high_count > 15) begin
                $fatal(1, "FAIL: [REQ_11] SCK frequency incorrect for prescaler=1, high_count=%0d", high_count);
            end
            
            wait_for_transaction();
            
            // Test with prescaler = 2 (divide by 4)
            reset_dut();
            mode = 2'b00;
            prescaller = 3'b010;
            lsbfirst = 0;
            
            @(negedge clk);
            @(negedge clk);
            
            @(negedge clk);
            data_drive = 8'hFF;
            wr = 1;
            @(negedge clk);
            wr = 0;
            
            wait (ss == 1'b0);
            
            high_count = 0;
            low_count = 0;
            
            // Sample for 20 clock cycles
            for (i = 0; i < 20; i++) begin
                @(posedge clk);
                if (sck == 1'b1) high_count++;
                else low_count++;
            end
            
            // With prescaler=2, SCK should toggle every 4 clocks
            if (high_count < 2 || high_count > 8) begin
                $fatal(1, "FAIL: [REQ_11] SCK frequency incorrect for prescaler=2, high_count=%0d", high_count);
            end
            
            wait_for_transaction();
            
            $display("Prescaler frequency test completed successfully");
        end
    endtask
    
    // Task to check SCK behavior with different CPHA values
    task check_cpha_behavior;
        integer i;
        begin
            $display("Testing SCK behavior with different CPHA values");
            
            // Test CPHA=0 (mode=2'b00)
            reset_dut();
            mode = 2'b00;
            prescaller = 3'b001;
            lsbfirst = 0;
            
            @(negedge clk);
            @(negedge clk);
            
            @(negedge clk);
            data_drive = 8'hA5;
            wr = 1;
            @(negedge clk);
            wr = 0;
            
            wait (ss == 1'b0);
            
            // For CPHA=0, first SCK edge should be rising
            @(posedge clk);
            if (sck !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_11] CPHA=0: SCK should start low");
            end
            
            wait_for_transaction();
            
            // Test CPHA=1 (mode=2'b01)
            reset_dut();
            mode = 2'b01;
            prescaller = 3'b001;
            lsbfirst = 0;
            
            @(negedge clk);
            @(negedge clk);
            
            @(negedge clk);
            data_drive = 8'hA5;
            wr = 1;
            @(negedge clk);
            wr = 0;
            
            wait (ss == 1'b0);
            
            // For CPHA=1, first SCK edge should be rising after data setup
            @(posedge clk);
            if (sck !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_11] CPHA=1: SCK should start low");
            end
            
            wait_for_transaction();
            
            $display("CPHA behavior test completed successfully");
        end
    endtask
    
    // Task to check SCK during idle state
    task check_idle_sck;
        begin
            $display("Testing SCK in idle state");
            
            // Reset DUT
            reset_dut();
            
            // Check SCK for each mode when idle
            // CPOL=0
            mode = 2'b00;
            @(negedge clk);
            @(negedge clk);
            if (sck !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_11] Idle SCK should be low for CPOL=0");
            end
            
            // CPOL=1
            mode = 2'b10;
            @(negedge clk);
            @(negedge clk);
            if (sck !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_11] Idle SCK should be high for CPOL=1");
            end
            
            $display("Idle SCK test completed successfully");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_11 testbench");
        
        // Initialize signals
        rst = 0;
        wr = 0;
        rd = 0;
        data_drive = 8'h00;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        
        // Run tests
        check_idle_sck();
        check_cpol_zero();
        check_cpol_one();
        check_prescaler_frequency();
        check_cpha_behavior();
        
        // All tests passed
        $display("PASS: [REQ_11]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_11] Testbench timeout");
    end

endmodule
