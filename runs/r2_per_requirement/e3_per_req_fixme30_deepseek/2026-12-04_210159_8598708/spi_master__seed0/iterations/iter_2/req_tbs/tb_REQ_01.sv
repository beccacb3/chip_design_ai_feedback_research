`timescale 1ns/1ps

module tb_REQ_01;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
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
    
    // Data bus driving signals
    logic [7:0] data_drive;
    logic data_drive_en;
    assign data = data_drive_en ? data_drive : 8'hzz;
    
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
    
    // Task to check reset state
    task check_reset_state;
        input string scenario;
        begin
            // Check buffer empty flag
            if (buffempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] %s: buffempty not high after reset, got %b", scenario, buffempty);
            end
            
            // Check slave select is high (inactive)
            if (ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] %s: ss not high after reset, got %b", scenario, ss);
            end
            
            // Check send error flag
            if (senderr !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] %s: senderr not low after reset, got %b", scenario, senderr);
            end
            
            // Check char received flag
            if (charreceived !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] %s: charreceived not low after reset, got %b", scenario, charreceived);
            end
            
            // Check SPI clock
            if (sck !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] %s: sck not low after reset, got %b", scenario, sck);
            end
            
            // Check MOSI - should be high when idle (ss high) per specification
            if (mosi !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] %s: mosi not high after reset (idle state), got %b", scenario, mosi);
            end
        end
    endtask
    
    // Task to apply reset
    task apply_reset;
        begin
            rst = 1'b1;
            @(posedge clk);
            #1;
            rst = 1'b0;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Task to initialize all inputs
    task init_inputs;
        begin
            data_drive = 8'h00;
            data_drive_en = 1'b0;
            wr = 1'b0;
            rd = 1'b0;
            prescaller = 3'b000;
            miso = 1'b0;
            lsbfirst = 1'b0;
            mode = 2'b00;
            res_senderr = 1'b0;
        end
    endtask
    
    // Test scenario: reset_active
    task test_reset_active;
        begin
            $display("Testing reset_active scenario...");
            
            // Initialize inputs
            init_inputs();
            
            // Apply reset
            rst = 1'b1;
            @(posedge clk);
            #1;
            
            // Check all outputs are in reset state
            check_reset_state("reset_active");
            
            // Check data bus is high impedance
            if (data !== 8'hzz) begin
                $fatal(1, "FAIL: [REQ_01] reset_active: data bus should be high impedance after reset");
            end
            
            // Release reset
            rst = 1'b0;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Test scenario: reset_released
    task test_reset_released;
        begin
            $display("Testing reset_released scenario...");
            
            // Initialize inputs
            init_inputs();
            
            // Apply reset
            rst = 1'b1;
            @(posedge clk);
            #1;
            
            // Release reset
            rst = 1'b0;
            @(posedge clk);
            #1;
            
            // Check outputs remain in reset state after release
            check_reset_state("reset_released");
            
            // Verify internal state by attempting operations
            // Check that buffer is empty and can accept data
            if (buffempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] reset_released: buffempty not high after reset release");
            end
            
            // Verify no spurious operations occur
            if (charreceived !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] reset_released: charreceived should be low after reset");
            end
            
            if (senderr !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] reset_released: senderr should be low after reset");
            end
            
            // Check that SPI clock is not running
            if (sck !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] reset_released: sck should be low after reset");
            end
            
            // Check slave select is inactive
            if (ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] reset_released: ss should be high after reset");
            end
            
            // Check data bus is high impedance
            if (data !== 8'hzz) begin
                $fatal(1, "FAIL: [REQ_01] reset_released: data bus should be high impedance after reset");
            end
        end
    endtask
    
    // Test scenario: reset during operation
    task test_reset_during_operation;
        begin
            $display("Testing reset during operation...");
            
            // Initialize inputs
            init_inputs();
            
            // Apply reset
            rst = 1'b1;
            @(posedge clk);
            #1;
            rst = 1'b0;
            @(posedge clk);
            #1;
            
            // Start a write operation
            data_drive = 8'hA5;
            data_drive_en = 1'b1;
            wr = 1'b1;
            @(posedge clk);
            #1;
            wr = 1'b0;
            data_drive_en = 1'b0;
            
            // Wait for transmission to start
            repeat (2) @(posedge clk);
            #1;
            
            // Apply reset during operation
            rst = 1'b1;
            @(posedge clk);
            #1;
            
            // Check reset state
            check_reset_state("reset_during_operation");
            
            // Release reset
            rst = 1'b0;
            @(posedge clk);
            #1;
            
            // Verify state is clean after reset
            check_reset_state("reset_released_after_operation");
        end
    endtask
    
    // Test scenario: reset with various configurations
    task test_reset_with_configs;
        begin
            $display("Testing reset with various configurations...");
            
            // Test with different prescaler values
            for (int i = 0; i < 8; i++) begin
                init_inputs();
                prescaller = i[2:0];
                lsbfirst = 1'b1;
                mode = 2'b11;
                
                // Apply reset
                rst = 1'b1;
                @(posedge clk);
                #1;
                rst = 1'b0;
                @(posedge clk);
                #1;
                
                // Check reset state
                check_reset_state($sformatf("reset_with_prescaler_%0d", i));
            end
            
            // Test with different modes
            for (int i = 0; i < 4; i++) begin
                init_inputs();
                mode = i[1:0];
                lsbfirst = 1'b0;
                prescaller = 3'b101;
                
                // Apply reset
                rst = 1'b1;
                @(posedge clk);
                #1;
                rst = 1'b0;
                @(posedge clk);
                #1;
                
                // Check reset state
                check_reset_state($sformatf("reset_with_mode_%0d", i));
            end
        end
    endtask
    
    // Test scenario: reset clears error flags
    task test_reset_clears_errors;
        begin
            $display("Testing reset clears error flags...");
            
            // Initialize inputs
            init_inputs();
            
            // Apply reset
            rst = 1'b1;
            @(posedge clk);
            #1;
            rst = 1'b0;
            @(posedge clk);
            #1;
            
            // Set send error flag
            res_senderr = 1'b0;
            // Try to write when buffer is empty (should succeed)
            data_drive = 8'h55;
            data_drive_en = 1'b1;
            wr = 1'b1;
            @(posedge clk);
            #1;
            wr = 1'b0;
            data_drive_en = 1'b0;
            
            // Try to write again (should cause error)
            data_drive = 8'hAA;
            data_drive_en = 1'b1;
            wr = 1'b1;
            @(posedge clk);
            #1;
            wr = 1'b0;
            data_drive_en = 1'b0;
            
            // Check that senderr is set
            if (senderr !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_01] reset_clears_errors: senderr should be set");
            end
            
            // Apply reset
            rst = 1'b1;
            @(posedge clk);
            #1;
            
            // Check that senderr is cleared
            if (senderr !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_01] reset_clears_errors: senderr not cleared by reset");
            end
            
            // Release reset
            rst = 1'b0;
            @(posedge clk);
            #1;
            
            // Verify clean state
            check_reset_state("reset_clears_errors");
        end
    endtask
    
    // Test scenario: reset initializes data bus
    task test_reset_data_bus;
        begin
            $display("Testing reset initializes data bus...");
            
            // Initialize inputs
            init_inputs();
            
            // Apply reset
            rst = 1'b1;
            @(posedge clk);
            #1;
            
            // Check data bus is high impedance
            if (data !== 8'hzz) begin
                $fatal(1, "FAIL: [REQ_01] reset_data_bus: data bus should be high impedance after reset");
            end
            
            // Release reset
            rst = 1'b0;
            @(posedge clk);
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all signals
        init_inputs();
        rst = 1'b0;
        
        // Wait for initial stabilization
        @(posedge clk);
        #1;
        
        // Run all test scenarios
        test_reset_active();
        test_reset_released();
        test_reset_during_operation();
        test_reset_with_configs();
        test_reset_clears_errors();
        test_reset_data_bus();
        
        // All tests passed
        $display("PASS: [REQ_01]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_01] Testbench timeout");
    end
    
endmodule
